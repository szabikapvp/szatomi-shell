// Hyprland plugin behind the shell's autoclicker. Hyprland's own send_shortcut can click a window in the background,
// but always at its top left corner, so this sends the same seat events at any point instead. The clicking runs on
// Hyprland's event loop, so even 1000 clicks a second cost no more than the events themselves.
//
//   hyprctl autoclicker start <button> <interval µs> window <address> <x 0-1> <y 0-1>
//   hyprctl autoclicker start <button> <interval µs> point <x> <y>      a window at a point of the layout
//   hyprctl autoclicker start <button> <interval µs> cursor             wherever the pointer is
//   hyprctl autoclicker stop
//   hyprctl autoclicker status                                          {"running":bool,"clicks":n}
//
// Starting while running switches to the new settings and keeps counting.
// It stops on its own when its window closes, and when the mouse is moved quickly, so there is always a way out.
// Stopping on its own posts autoclicker>>stopped,<closed|moved> on the event socket.

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/ipc/s1/S1.hpp>
#include <hyprland/src/ipc/s2/S2.hpp>
#include <hyprland/src/helpers/time/Time.hpp>

#include <chrono>
#include <format>
#include <sstream>

using namespace std::chrono;

inline HANDLE PHANDLE = nullptr;

namespace {
    enum class eTarget : uint8_t {
        WINDOW,
        POINT,
        CURSOR,
    };

    struct {
        bool                        running = false;
        eTarget                     target  = eTarget::CURSOR;
        uint32_t                    button  = 272;
        microseconds                interval{100000};
        steady_clock::time_point    next;
        PHLWINDOWREF                window;
        Vector2D                    position;
        uint64_t                    clicks = 0;
        wl_event_source*            timer  = nullptr;
        SP<IPC::Socket1::SCommand>  command;
    } state;

    // The pointer is lent to the target for a click, then handed back to what was under the real cursor
    struct {
        WP<CWLSurfaceResource> target;
        WP<CWLSurfaceResource> previous;
        bool                   lent  = false;
        wl_event_source*       timer = nullptr;
    } loan;

    // Where the mouse was a moment ago. A hand that crosses this far in that time wants it to stop
    struct {
        Vector2D                 at;
        steady_clock::time_point since;
    } hand;
    constexpr auto   HAND_TIME     = milliseconds(100);
    constexpr double HAND_DISTANCE = 600;

    // A burst after a stall would land as a flood, so the clock catches up by at most this many clicks per tick
    constexpr int MAX_CATCH_UP = 4;
    // Xwayland queues a button and only delivers it after reading everything sent with it, by which time a leave sent
    // in the same batch has taken the window away. So its windows keep the pointer for a moment before it goes back
    constexpr int X11_LOAN_MS = 10;

    uint32_t nowMs() {
        return Time::millis(Time::steadyNow());
    }

    // Gives the pointer back to the surface under the real cursor, unless moving the mouse already did
    void giveBack() {
        if (!loan.lent)
            return;
        loan.lent = false;
        if (loan.timer)
            wl_event_source_timer_update(loan.timer, 0);

        const auto target = loan.target.lock();
        if (!target || g_pSeatManager->m_state.pointerFocus.lock() != target)
            return;

        const auto previous     = loan.previous.lock();
        const auto previousView = previous ? Desktop::View::CWLSurface::fromResource(previous) : nullptr;
        const auto previousBox  = previousView ? previousView->getSurfaceBoxGlobal() : std::nullopt;
        g_pSeatManager->setPointerFocus(previousBox ? previous : nullptr, previousBox ? g_pInputManager->getMouseCoordsInternal() - previousBox->pos() : Vector2D{});
        g_pSeatManager->sendPointerFrame();
    }

    int onLoanEnd(void*) {
        giveBack();
        return 0;
    }

    void stop(const std::string& reason) {
        giveBack();
        if (!state.running)
            return;
        state.running = false;
        state.window.reset();
        if (state.timer)
            wl_event_source_timer_update(state.timer, 0);
        if (!reason.empty())
            IPC::Socket2::sock()->postEvent({.event = "autoclicker", .data = std::format("stopped,{}", reason)});
    }

    void pressAndRelease() {
        g_pSeatManager->sendPointerButton(nowMs(), state.button, WL_POINTER_BUTTON_STATE_PRESSED);
        g_pSeatManager->sendPointerFrame();
        g_pSeatManager->sendPointerButton(nowMs(), state.button, WL_POINTER_BUTTON_STATE_RELEASED);
        g_pSeatManager->sendPointerFrame();
    }

    // Points the pointer at the window's surface under pos just for the click, the way Hyprland's own send_shortcut does
    void clickWindowAt(PHLWINDOW window, const Vector2D& pos) {
        // Xwayland windows are one surface, and the hit test asserts on them. Their surface can be scaled apart from the layout
        const bool               x11 = window->backend().isX11();
        Vector2D                 local;
        SP<CWLSurfaceResource>   surface = x11 ? nullptr : Desktop::viewState()->hitTest().windowSurfaceAt(pos, window, local);
        if (!surface) {
            const auto box = window->surfaceLogicalBox();
            surface        = window->resource();
            local          = box ? (pos - box->pos()) * (x11 ? window->backend().surfaceScale() : 1.0) : Vector2D{};
        }
        if (!surface)
            return;

        // A loan still running for another surface ends first, so the right surface gets the pointer back
        if (loan.lent && loan.target.lock() != surface)
            giveBack();

        const auto current = g_pSeatManager->m_state.pointerFocus.lock();
        if (!loan.lent) {
            // Already under the real cursor, so there's nothing to lend or give back
            if (current == surface) {
                g_pSeatManager->sendPointerMotion(nowMs(), local);
                g_pSeatManager->sendPointerFrame();
                pressAndRelease();
                return;
            }
            loan.previous = current;
        }
        loan.target = surface;
        loan.lent   = true;

        g_pSeatManager->setPointerFocus(surface, local);
        g_pSeatManager->sendPointerMotion(nowMs(), local);
        g_pSeatManager->sendPointerFrame();
        pressAndRelease();

        if (x11)
            wl_event_source_timer_update(loan.timer, X11_LOAN_MS);
        else
            giveBack();
    }

    void click() {
        switch (state.target) {
            case eTarget::CURSOR: pressAndRelease(); break;

            case eTarget::POINT: {
                const auto window = Desktop::viewState()->hitTest().windowAt(state.position, Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS |
                                                                                                  Desktop::View::ALLOW_FLOATING);
                if (window)
                    clickWindowAt(window, state.position);
                break;
            }

            case eTarget::WINDOW: {
                const auto window = state.window.lock();
                const auto box    = window ? window->logicalBox() : std::nullopt;
                if (box)
                    clickWindowAt(window, box->pos() + box->size() * state.position);
                break;
            }
        }
        state.clicks++;
    }

    int onTick(void*) {
        if (!state.running)
            return 0;

        if (state.target == eTarget::WINDOW && (state.window.expired() || !state.window->mapped())) {
            stop("closed");
            return 0;
        }

        const auto now = steady_clock::now();

        if (now - hand.since >= HAND_TIME) {
            const auto at      = g_pInputManager->getMouseCoordsInternal();
            // A tick can come late, so it's the speed that counts
            const auto passed  = duration_cast<duration<double>>(now - hand.since) / duration_cast<duration<double>>(HAND_TIME);
            const auto quickly = at.distance(hand.at) > HAND_DISTANCE * passed;
            hand.at    = at;
            hand.since = now;
            if (quickly) {
                stop("moved");
                return 0;
            }
        }

        // Nothing lands behind a lock screen, and a click mid drag would pull the pointer away from it
        const bool hold = g_pSessionLockManager->isSessionLocked() || (state.target != eTarget::CURSOR && g_pInputManager->hasHeldButtons());

        int due = 0;
        while (state.next <= now && due < MAX_CATCH_UP) {
            state.next += state.interval;
            due++;
        }
        if (state.next <= now)
            state.next = now + state.interval;

        for (int i = 0; i < due && !hold && state.running; i++)
            click();

        // Slow clicking still has to notice the hand
        const auto wait = std::min(duration_cast<milliseconds>(state.next - steady_clock::now()), duration_cast<milliseconds>(HAND_TIME)).count();
        wl_event_source_timer_update(state.timer, std::max<long>(1, wait));
        return 0;
    }

    std::string start(std::istringstream& args) {
        uint32_t    button   = 0;
        int64_t     interval = 0;
        std::string target;
        args >> button >> interval >> target;

        if (button < 272 || button > 274)
            return "error: button must be 272, 273 or 274";
        if (interval < 1000)
            return "error: interval must be at least 1000 µs";

        PHLWINDOWREF window;
        Vector2D     position;
        eTarget      kind;

        if (target == "window") {
            std::string address;
            args >> address >> position.x >> position.y;
            const auto value = std::stoull(address, nullptr, 16);
            for (const auto& w : Desktop::viewState()->windows()) {
                if (reinterpret_cast<uintptr_t>(w.get()) == value && w->mapped())
                    window = w;
            }
            if (!window)
                return "error: no window " + address;
            position = position.clamp({0, 0}, {1, 1});
            kind     = eTarget::WINDOW;
        } else if (target == "point") {
            args >> position.x >> position.y;
            kind = eTarget::POINT;
        } else if (target == "cursor")
            kind = eTarget::CURSOR;
        else
            return "error: target must be window, point or cursor";

        if (args.fail())
            return "error: missing arguments";

        state.target   = kind;
        state.button   = button;
        state.interval = microseconds{interval};
        state.window   = window;
        state.position = position;
        // Changing settings mid run starts again with them, the count goes on
        if (!state.running) {
            state.clicks = 0;
            hand.at      = g_pInputManager->getMouseCoordsInternal();
            hand.since   = steady_clock::now();
        }
        state.next     = steady_clock::now();
        state.running  = true;
        wl_event_source_timer_update(state.timer, 1);
        return "ok";
    }

    IPC::Socket1::SResponse onCommand(const IPC::Socket1::SRequest& request) {
        std::istringstream args(request.command);
        std::string        name, action;
        args >> name >> action;

        try {
            if (action == "start")
                return start(args);
            if (action == "stop") {
                stop("");
                return "ok";
            }
            if (action == "status")
                return std::format(R"({{"running":{},"clicks":{}}})", state.running, state.clicks);
        } catch (const std::exception& e) { return std::string("error: ") + e.what(); }

        return "error: use start, stop or status";
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    if (std::string{__hyprland_api_get_hash()} != __hyprland_api_get_client_hash())
        throw std::runtime_error("[autoclicker] built for a different Hyprland, rebuild it");

    state.timer   = wl_event_loop_add_timer(g_pCompositor->m_wlEventLoop, onTick, nullptr);
    loan.timer    = wl_event_loop_add_timer(g_pCompositor->m_wlEventLoop, onLoanEnd, nullptr);
    state.command = HyprlandAPI::registerHyprCtlCommand(PHANDLE, {.name = "autoclicker", .match = IPC::Socket1::COMMAND_MATCH_PREFIX, .handler = onCommand});

    return {"autoclicker", "Clicks windows in the background for the Quickshell autoclicker", "quickshell", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    stop("");
    if (state.command)
        HyprlandAPI::unregisterHyprCtlCommand(PHANDLE, state.command);
    if (state.timer)
        wl_event_source_remove(state.timer);
    if (loan.timer)
        wl_event_source_remove(loan.timer);
    state.timer = nullptr;
    loan.timer  = nullptr;
}

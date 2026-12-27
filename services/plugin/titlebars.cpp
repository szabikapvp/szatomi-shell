// Title bars for floating windows: the name on the left, a close button on the right. The bar moves the window.
// Windows that draw their own, like GTK's, don't get a second one. The shell says how they look:
//
//   hyprctl titlebars <height> <font px> <ground> <text> <muted> <hover> <font…>     colors are aarrggbb
//   hyprctl titlebars off

#include "plugin.hpp"
#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/desktop/view/window/WaylandBackend.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/desktop/view/window/WindowMetadata.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/ipc/s1/S1.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/protocols/XDGDecoration.hpp>
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/render/Context.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/Texture.hpp>
#include <hyprland/src/render/decorations/DecorationPositioner.hpp>
#include <hyprland/src/render/decorations/IHyprWindowDecoration.hpp>
#include <hyprland/src/render/pass/RectPassElement.hpp>
#include <hyprland/src/render/pass/TexPassElement.hpp>

#include <cairo/cairo.h>
#include <sstream>

namespace {
    struct SLook {
        bool        on     = false;
        int         height = 30;
        int         size   = 13;
        CHyprColor  ground, text, muted, hover;
        std::string font = "Geist";
        // Goes up with every change, so the bars draw their pictures again
        int         version = 0;
    } look;

    class CTitlebar;
    std::vector<WP<CTitlebar>>  bars;
    SP<IPC::Socket1::SCommand>  command;
    std::vector<CHyprSignalListener> listeners;
    // The close button that was pressed, or whether the window is being moved by its bar
    WP<CTitlebar>               pressed;
    bool                        moving = false;
    // A look at what the pointer is on, still to come
    bool                        hoverDue = false;
    UP<SEventLoopDoLaterLock>   hoverLock;

    // Whether the program leaves its title to Hyprland. The ones that draw their own don't ask, or ask for their own
    bool wantsBar(PHLWINDOW window) {
        const auto traits = window->backend().traits();
        if (traits.overrideRedirect || traits.suggestsNoBorder)
            return false;
        if (window->backend().isX11())
            return true;
        const auto backend  = dynamic_cast<Desktop::View::CWaylandBackend*>(&window->backend());
        const auto surface  = backend ? backend->m_resource.lock() : nullptr;
        const auto toplevel = surface ? surface->m_toplevel.lock() : nullptr;
        if (!toplevel || !toplevel->m_resource)
            return false;
        const auto found = PROTO::xdgDecoration->m_decorations.find(toplevel->m_resource->resource());
        return found != PROTO::xdgDecoration->m_decorations.end() && found->second->mostRecentlyRequested != ZXDG_TOPLEVEL_DECORATION_V1_MODE_CLIENT_SIDE;
    }

    class CTitlebar : public IHyprWindowDecoration {
      public:
        explicit CTitlebar(PHLWINDOW window) : IHyprWindowDecoration(window), m_window(window) {}
        ~CTitlebar() override {
            std::erase_if(bars, [this](const auto& one) { return one.expired() || one.get() == this; });
        }

        WP<CTitlebar> m_own;

        bool shown() const {
            const auto window = m_window.lock();
            return look.on && window && window->mapped() && window->isFloating() && !Fullscreen::controller()->isFullscreen(window) && wantsBar(window);
        }

        SDecorationPositioningInfo getPositioningInfo() override {
            SDecorationPositioningInfo info;
            info.policy = DECORATION_POSITION_STICKY;
            info.edges  = DECORATION_EDGE_TOP;
            // Before the ring, which has 10000, so the ring goes around the bar too
            info.priority       = 10005;
            info.reserved       = true;
            info.desiredExtents = {{0, shown() ? look.height : 0}, {0, 0}};
            return info;
        }
        void onPositioningReply(const SDecorationPositioningReply& reply) override {
            m_place = reply.assignedGeometry;
        }
        eDecorationType getDecorationType() override {
            return DECORATION_CUSTOM;
        }
        eDecorationLayer getDecorationLayer() override {
            return DECORATION_LAYER_UNDER;
        }
        uint64_t getDecorationFlags() override {
            return DECORATION_ALLOWS_MOUSE_INPUT | DECORATION_PART_OF_MAIN_WINDOW;
        }
        std::string getDisplayName() override {
            return "szatomi title bar";
        }
        void updateWindow(PHLWINDOW) override {
            if (shown() != m_shown)
                refresh();
            damageEntire();
        }
        void damageEntire() override {
            if (m_shown)
                g_pHyprRenderer->damageBox(box().expand(2));
        }

        // Asks for its place again, after the window started or stopped floating or the look changed
        void refresh() {
            const auto window = m_window.lock();
            if (!window)
                return;
            damageEntire();
            m_shown = shown();
            g_pDecorationPositioner->repositionDeco(this);
            g_pDecorationPositioner->forceRecalcFor(window);
            window->presentation().updateDecorations();
            damageEntire();
        }

        CBox box() const {
            const auto window = m_window.lock();
            if (!window)
                return {};
            const auto shift = window->presentation().renderPresentation();
            CBox       at    = m_place;
            at.translate(g_pDecorationPositioner->getEdgeDefinedPoint(DECORATION_EDGE_TOP, m_window));
            return at.translate(shift.workspaceOffset + shift.floatingOffset);
        }
        // A square at the end of the bar
        CBox button() const {
            const auto at = box();
            return {at.x + at.w - at.h, at.y, at.h, at.h};
        }

        void setHover(bool on) {
            if (m_hover == on)
                return;
            m_hover = on;
            damageEntire();
        }

        void draw(Render::CRenderContext& ctx, PHLMONITOR monitor, float const& a, const Render::SWindowRenderPresentation& presentation) override {
            const auto window = m_window.lock();
            if (!m_shown || !window)
                return;

            const auto scale = monitor->m_scale;
            const auto local = [&](CBox at) { return at.translate(-monitor->m_position).scale(scale).round(); };
            CBox       at    = m_place;
            at.translate(g_pDecorationPositioner->getEdgeDefinedPoint(DECORATION_EDGE_TOP, m_window)).translate(presentation.workspaceOffset + presentation.floatingOffset);
            auto&      pass  = Render::IHyprRenderer::currentPass(ctx);

            // Under the window's rounded corners too, or what is behind would show there
            CRectPassElement::SRectData ground;
            ground.box                   = local({at.x, at.y, at.w, at.h + window->presentation().rounding()});
            ground.color                 = look.ground.modifyA(look.ground.a * a);
            ground.round                 = std::round(window->presentation().rounding() * scale);
            ground.workspacePresentation = presentation;
            pass.add(makeUnique<CRectPassElement>(ground));

            const auto end = local({at.x + at.w - at.h, at.y, at.h, at.h});
            if (m_hover) {
                CRectPassElement::SRectData under;
                const auto                  inset = at.h * 0.1;
                under.box                         = local({at.x + at.w - at.h + inset, at.y + inset, at.h - inset * 2, at.h - inset * 2});
                under.color                       = look.hover.modifyA(look.hover.a * a);
                under.round                       = std::round(4 * scale);
                under.workspacePresentation       = presentation;
                pass.add(makeUnique<CRectPassElement>(under));
            }

            const bool active = Desktop::focusState()->window() == window;
            const int  room   = std::max(0.0, std::floor((at.w - at.h - at.h * 0.4) * scale));
            const auto name   = window->metadata().title();
            if (name != m_drawnName || active != m_drawnActive || room != m_drawnRoom || scale != m_drawnScale || look.version != m_drawnVersion) {
                m_drawnName = name, m_drawnActive = active, m_drawnRoom = room, m_drawnScale = scale, m_drawnVersion = look.version;
                const auto color = active ? look.text : look.muted;
                m_name           = name.empty() || room < 8 ? nullptr : g_pHyprRenderer->renderText(name, color, std::round(look.size * scale), false, look.font, room);
                m_cross          = cross(end.w, color);
            }
            const auto put = [&](SP<Render::ITexture> texture, CBox where) {
                if (!texture || texture->m_size.x < 1)
                    return;
                CTexPassElement::SRenderData data;
                data.tex                   = texture;
                data.box                   = where;
                data.a                     = a;
                data.workspacePresentation = presentation;
                pass.add(makeUnique<CTexPassElement>(std::move(data)));
            };
            const auto whole = local(at);
            if (m_name)
                put(m_name, CBox{whole.x + at.h * 0.3 * scale, whole.y + (whole.h - m_name->m_size.y) / 2, m_name->m_size.x, m_name->m_size.y}.round());
            put(m_cross, end);
        }

        PHLWINDOWREF m_window;
        bool         m_shown = false;

      private:
        // The close icon, 16 of the 30 high
        static SP<Render::ITexture> cross(int side, const CHyprColor& color) {
            if (side < 4)
                return nullptr;
            const auto surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, side, side);
            const auto cairo   = cairo_create(surface);
            const auto unit = side / 30.0, from = 10.5 * unit, to = 19.5 * unit;
            cairo_set_source_rgba(cairo, color.r, color.g, color.b, color.a);
            cairo_set_line_width(cairo, 1.2 * unit);
            cairo_set_line_cap(cairo, CAIRO_LINE_CAP_ROUND);
            cairo_move_to(cairo, from, from);
            cairo_line_to(cairo, to, to);
            cairo_move_to(cairo, to, from);
            cairo_line_to(cairo, from, to);
            cairo_stroke(cairo);
            cairo_surface_flush(surface);
            const auto texture = g_pHyprRenderer->createTexture(surface);
            cairo_destroy(cairo);
            cairo_surface_destroy(surface);
            return texture;
        }

        CBox                  m_place;
        bool                  m_hover = false;
        SP<Render::ITexture>  m_name, m_cross;
        std::string           m_drawnName;
        bool                  m_drawnActive  = false;
        int                   m_drawnRoom    = -1;
        float                 m_drawnScale   = 0;
        int                   m_drawnVersion = -1;
    };

    void add(PHLWINDOW window) {
        for (const auto& bar : bars) {
            if (bar && bar->m_window == window)
                return;
        }
        auto bar   = makeShared<CTitlebar>(window);
        bar->m_own = bar;
        bars.emplace_back(bar);
        HyprlandAPI::addWindowDecoration(PHANDLE, window, bar);
        if (const auto one = bars.back().lock())
            one->refresh();
    }

    // The bar under the pointer, when nothing is in front of it
    SP<CTitlebar> barAt(const Vector2D& at) {
        if (!look.on || g_pSessionLockManager->isSessionLocked())
            return nullptr;
        const auto focus = g_pSeatManager->m_state.pointerFocus.lock();
        const auto view  = focus ? Desktop::View::CWLSurface::fromResource(focus) : nullptr;
        if (view && view->view() && view->view()->type() != Desktop::View::VIEW_TYPE_WINDOW && view->view()->type() != Desktop::View::VIEW_TYPE_SUBSURFACE)
            return nullptr;
        const auto window = Desktop::viewState()->hitTest().windowAt(at, Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS | Desktop::View::ALLOW_FLOATING);
        for (const auto& one : bars) {
            const auto bar = one.lock();
            if (bar && bar->m_shown && bar->m_window == window && bar->box().containsPoint(at))
                return bar;
        }
        return nullptr;
    }

    void onButton(const IPointer::SButtonEvent& event, Event::SCallbackInfo& info) {
        if (event.button != BTN_LEFT)
            return;
        const auto at = g_pInputManager->getMouseCoordsInternal();
        if (event.state == WL_POINTER_BUTTON_STATE_RELEASED) {
            if (moving) {
                moving         = false;
                info.cancelled = true;
                g_layoutManager->endDragTarget();
            } else if (const auto bar = pressed.lock()) {
                info.cancelled = true;
                // Let go somewhere else means no
                if (bar->button().containsPoint(at) && !bar->m_window.expired())
                    bar->m_window->sendClose();
            }
            pressed.reset();
            return;
        }
        // With a held modifier it's one of Hyprland's own shortcuts
        if (g_pInputManager->getModsFromAllKBs() & (Input::HL_MODIFIER_SHIFT | Input::HL_MODIFIER_CTRL | Input::HL_MODIFIER_ALT | Input::HL_MODIFIER_META))
            return;
        const auto bar = barAt(at);
        if (!bar)
            return;
        info.cancelled    = true;
        const auto window = bar->m_window.lock();
        Desktop::focusState()->fullWindowFocus(window, Desktop::FOCUS_REASON_CLICK);
        g_layoutManager->bringTargetToTop(window->layoutTarget());
        if (bar->button().containsPoint(at))
            pressed = bar->m_own;
        else {
            moving = true;
            g_layoutManager->beginDragTarget(window->layoutTarget(), MBIND_MOVE);
        }
    }

    void hover() {
        if (!look.on || moving)
            return;
        const auto at    = g_pInputManager->getMouseCoordsInternal();
        const auto under = barAt(at);
        for (const auto& one : bars) {
            if (const auto bar = one.lock())
                bar->setHover(bar == under && bar->button().containsPoint(at));
        }
    }

    CHyprColor color(const std::string& hex) {
        return CHyprColor{std::stoull(hex, nullptr, 16)};
    }

    IPC::Socket1::SResponse onCommand(const IPC::Socket1::SRequest& request) {
        std::istringstream args(request.command);
        std::string        name, first;
        args >> name >> first;
        try {
            if (first == "off")
                look.on = false;
            else {
                SLook       next;
                std::string ground, text, muted, hover;
                next.on     = true;
                next.height = std::stoi(first);
                args >> next.size >> ground >> text >> muted >> hover >> std::ws;
                std::getline(args, next.font);
                next.ground = color(ground), next.text = color(text), next.muted = color(muted), next.hover = color(hover);
                if (next.height < 10 || next.height > 200 || next.size < 4 || next.size > 100 || next.font.empty())
                    return "error: height, font size, four colors and a font";
                next.version = look.version;
                look         = next;
            }
        } catch (const std::exception& e) { return std::string("error: ") + e.what(); }
        look.version++;
        for (const auto& one : bars) {
            if (const auto bar = one.lock())
                bar->refresh();
        }
        return "ok";
    }
}

void Titlebars::init() {
    command = HyprlandAPI::registerHyprCtlCommand(PHANDLE, {.name = "titlebars", .match = IPC::Socket1::COMMAND_MATCH_PREFIX, .handler = onCommand});

    auto&      events  = Event::bus()->m_events;
    const auto refresh = [](PHLWINDOW window) {
        for (const auto& one : bars) {
            if (const auto bar = one.lock(); bar && bar->m_window == window)
                bar->refresh();
        }
    };
    listeners.push_back(events.window.open.listen([](PHLWINDOW window) { add(window); }));
    listeners.push_back(events.window.floating.listen(refresh));
    listeners.push_back(events.window.fullscreen.listen(refresh));
    listeners.push_back(events.window.title.listen([](PHLWINDOW window) {
        for (const auto& one : bars) {
            if (const auto bar = one.lock(); bar && bar->m_window == window)
                bar->damageEntire();
        }
    }));
    listeners.push_back(events.input.mouse.button.listen([](const IPointer::SButtonEvent& event, Event::SCallbackInfo& info) { onButton(event, info); }));
    listeners.push_back(events.input.mouse.move.listen([](const Vector2D&, Event::SCallbackInfo&) {
        // Hyprland says it before it knows what the pointer is on now
        if (hoverDue)
            return;
        hoverDue  = true;
        hoverLock = g_pEventLoopManager->doLaterLock([] {
            hoverDue = false;
            hover();
        });
    }));

    for (const auto& window : Desktop::viewState()->windows()) {
        if (window->mapped())
            add(window);
    }
}

void Titlebars::exit() {
    listeners.clear();
    hoverLock.reset();
    if (command)
        HyprlandAPI::unregisterHyprCtlCommand(PHANDLE, command);
    // The windows give their space back first
    look.on = false;
    for (const auto& one : std::vector(bars)) {
        const auto bar = one.lock();
        if (!bar)
            continue;
        bar->refresh();
        HyprlandAPI::removeWindowDecoration(PHANDLE, bar.get());
    }
    bars.clear();
}

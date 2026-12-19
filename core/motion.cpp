#include "motion.h"

#include <algorithm>
#include <cmath>

namespace krellis {

double PlayfulMotion::glide(double t)
{
    const double u = 1 - t;
    return t * t * (3 - 2 * t) + launch * t * u * u;
}

double PlayfulMotion::pop(double t)
{
    // Reach 102% just past halfway, then settle with zero speed at both ends of the return.
    if (t <= .55) {
        const double u = 1 - t / .55;
        return 1.02 - .10 * u * u;
    }
    const double u = (1 - t) / .45;
    return 1 + .02 * u * u * (3 - 2 * u);
}

double PlayfulMotion::compression(double t)
{
    if (t <= .48 || t >= 1) return 1;
    const double u = (t - .48) / .52;
    const double pulse = 4 * u * (1 - u);
    return 1 - .018 * pulse * pulse;
}

double easeOutQuint(double t)
{
    return 1 - std::pow(1 - std::min(1.0, std::max(0.0, t)), 5);
}

Rect lerpRect(const Rect &a, const Rect &b, double t)
{
    return {a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.w + (b.w - a.w) * t, a.h + (b.h - a.h) * t};
}

bool sameRectEps(const Rect &a, const Rect &b, double eps)
{
    return std::abs(a.x - b.x) < eps && std::abs(a.y - b.y) < eps && std::abs(a.w - b.w) < eps
        && std::abs(a.h - b.h) < eps;
}

RectSpring::RectSpring(SpringFactory make, const Rect &initial)
    : value(initial), target(initial)
{
    const double start[4] = {initial.x, initial.y, initial.w, initial.h};
    for (int i = 0; i < 4; ++i) {
        m_spring[i].reset(make());
        m_spring[i]->reset(start[i], 0);
        m_spring[i]->setAnchor(start[i]);
    }
}

RectSpring::~RectSpring() = default;

void RectSpring::retune(SpringFactory make)
{
    for (auto &axis : m_spring) axis.reset(make());
    apply(value, velocity); // keep the current trajectory; step supplies the live anchors
}

bool RectSpring::moving() const
{
    return !sameRectEps(value, target) || !sameRectEps(velocity, Rect{0, 0, 0, 0});
}

bool RectSpring::step(double dt)
{
    dt = std::min(dt > 0 ? dt : 0.016, Motion::maxStep);
    double *v[] = {&value.x, &value.y, &value.w, &value.h};
    double *t[] = {&target.x, &target.y, &target.w, &target.h};
    double *vel[] = {&velocity.x, &velocity.y, &velocity.w, &velocity.h};
    bool moving = false;
    for (int i = 0; i < 4; ++i) {
        m_spring[i]->setAnchor(*t[i]);
        m_spring[i]->advance(dt);
        *v[i] = m_spring[i]->position();
        *vel[i] = m_spring[i]->velocity();
        // An underdamped zoom can pass through zero on a very large change of scale.
        if (i >= 2 && *t[i] > 0 && *v[i] < .85 * *t[i] && *vel[i] < 0) {
            *v[i] = .85 * *t[i];
            *vel[i] = 0;
            m_spring[i]->reset(*v[i], 0);
        }
        moving = moving || m_spring[i]->moving();
    }
    if (!moving) {
        finish();
        return false;
    }
    return true;
}

void RectSpring::finish()
{
    apply(target, Rect{0, 0, 0, 0});
}

void RectSpring::jump(const Rect &rect)
{
    target = rect;
    finish();
}

void RectSpring::stop()
{
    apply(value, Rect{0, 0, 0, 0});
}

void RectSpring::apply(const Rect &rect, const Rect &speed)
{
    value = rect;
    velocity = speed;
    m_spring[0]->reset(rect.x, speed.x);
    m_spring[1]->reset(rect.y, speed.y);
    m_spring[2]->reset(rect.w, speed.w);
    m_spring[3]->reset(rect.h, speed.h);
}

void LayoutTween::begin(std::map<std::string, Rect> f, double nowMs, double durationMs, double launchSpeed)
{
    launch = launchSpeed;
    initialVelocity.clear();
    // Captures come from apply(): carry the actual velocity through an interrupted glide.
    for (const auto &[id, rect] : f) {
        const auto it = samples.find(id);
        if (active() && it != samples.end() && nowMs - it->second.time <= Motion::maxStep * 1000
            && sameRectEps(rect, it->second.value, 1e-5))
            initialVelocity[id] = it->second.velocity;
    }
    samples.clear();
    from = std::move(f);
    start = now = nowMs;
    duration = durationMs;
    progress = from.empty() || duration <= 0 ? 1 : 0;
}

bool LayoutTween::step(double nowMs, double durationMs)
{
    now = nowMs;
    if (durationMs >= 0) duration = durationMs;
    progress = duration > 0 ? std::clamp((nowMs - start) / duration, 0.0, 1.0) : 1;
    if (progress >= 1) stop();
    return active();
}

void LayoutTween::stop()
{
    progress = 1;
    from.clear();
    samples.clear();
    initialVelocity.clear();
}

Rect LayoutTween::apply(const std::string &id, const Rect &target) const
{
    const auto it = from.find(id);
    if (it == from.end() || !active()) return target;
    const Rect &a = it->second;
    const auto velocity = initialVelocity.find(id);
    const Rect v = velocity == initialVelocity.end()
        ? Rect{launch * (target.x - a.x) / duration, launch * (target.y - a.y) / duration,
               launch * (target.w - a.w) / duration, launch * (target.h - a.h) / duration}
        : velocity->second;
    const double t = progress, u = 1 - t;
    const double h = t * t * (3 - 2 * t), tangent = t * u * u;
    auto component = [&](double x, double y, double speed) {
        return x + (y - x) * h + speed * duration * tangent;
    };
    auto derivative = [&](double x, double y, double speed) {
        return (y - x) * 6 * t * u / duration + speed * u * (1 - 3 * t);
    };
    Rect value{component(a.x, target.x, v.x), component(a.y, target.y, v.y),
               component(a.w, target.w, v.w), component(a.h, target.h, v.h)};
    Rect speed{derivative(a.x, target.x, v.x), derivative(a.y, target.y, v.y),
               derivative(a.w, target.w, v.w), derivative(a.h, target.h, v.h)};
    // A reversal can carry an edge past its target, but must never invert a rectangle.
    if (value.w < 0) { value.w = 0; speed.w = 0; }
    if (value.h < 0) { value.h = 0; speed.h = 0; }
    samples[id] = {value, speed, now};
    return value;
}

std::function<double(double)> cubicBezier(double x1, double y1, double x2, double y2)
{
    auto sample = [](double a, double b, double t) {
        return ((1 - 3 * b + 3 * a) * t + (3 * b - 6 * a)) * t * t + 3 * a * t;
    };
    return [=](double x) {
        if (x <= 0)
            return 0.0;
        if (x >= 1)
            return 1.0;
        double lo = 0, hi = 1, t = x;
        for (int i = 0; i < 24; ++i) {
            const double v = sample(x1, x2, t);
            if (std::abs(v - x) < 1e-5)
                break;
            if (v < x)
                lo = t;
            else
                hi = t;
            t = (lo + hi) / 2;
        }
        return sample(y1, y2, t);
    };
}

const std::function<double(double)> DOCK_EASE = cubicBezier(0.2, 0.75, 0.2, 1);

namespace HyprlandMotion {
// Window styles/preset adapted from Hyprland v0.54.0 (vaxerski, 2022-2026).
// BSD-3-Clause notice: LICENSES/Hyprland-BSD-3-Clause.txt.
double ease(double progress)
{
    static const auto curve = cubicBezier(.23, 1, .32, 1);
    return curve(progress);
}

double fade(double progress)
{
    static const auto curve = cubicBezier(.5, .5, .75, 1);
    return curve(progress);
}

Rect collapsed(const Rect &rect, const Rect &output, const std::string &style)
{
    if (style == "gnomed") return {rect.x, rect.y + rect.h / 2, rect.w, 0};
    if (style == "slide") {
        // Nearest output edge, with Hyprland's bottom/left/right/top tie order.
        const double cx = rect.x + rect.w / 2, cy = rect.y + rect.h / 2;
        const double top = cy - output.y, right = output.x + output.w - cx;
        const double bottom = output.y + output.h - cy, left = cx - output.x;
        const double nearest = std::min({top, right, bottom, left});
        Rect off = rect;
        if (bottom == nearest) off.y = output.y + output.h;
        else if (left == nearest) off.x -= rect.w;
        else if (right == nearest) off.x += rect.w;
        else off.y = output.y - rect.h;
        return off;
    }
    const double width = std::min(rect.w, std::max(5.0, rect.w * .87));
    const double height = std::min(rect.h, std::max(5.0, rect.h * .87));
    return {rect.x + (rect.w - width) / 2, rect.y + (rect.h - height) / 2, width, height};
}
} // namespace HyprlandMotion

} // namespace krellis

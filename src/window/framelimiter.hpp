#pragma once

#include <algorithm>
#include <chrono>

#include <qchronotimer.h>
#include <qnamespace.h>

#include "rendercontrol.hpp"

namespace qs::window {

// Holds one window to WindowRenderControl::maxFps() (ActivSpot patch). Works on a schedule rather
// than the gap to the previous frame, so a frame that is a little late doesn't push back the ones
// after it and the average stays at the cap.
class FrameLimiter {
public:
	FrameLimiter() {
		this->timer.setSingleShot(true);
		this->timer.setTimerType(Qt::PreciseTimer);
	}

	// Emits timeout() when a frame refused by permitted() may be drawn.
	QChronoTimer timer;

	bool permitted() {
		if (WindowRenderControl::maxFps() <= 0) return true;

		auto wait = this->next - std::chrono::steady_clock::now();
		if (wait <= std::chrono::nanoseconds::zero()) return true;

		if (!this->timer.isActive()) {
			this->timer.setInterval(std::chrono::duration_cast<std::chrono::nanoseconds>(wait));
			this->timer.start();
		}

		return false;
	}

	void presented() {
		auto fps = WindowRenderControl::maxFps();
		if (fps <= 0) return;

		auto interval = std::chrono::nanoseconds(1000000000LL / fps);
		// After a pause start over from now instead of catching up with a burst.
		this->next = std::max(this->next + interval, std::chrono::steady_clock::now() + interval / 2);
	}

private:
	std::chrono::steady_clock::time_point next;
};

} // namespace qs::window

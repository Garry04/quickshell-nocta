#pragma once

class QObject;

namespace qs::launch {

// Reads QS_ANIMATION_FPS_FILE and keeps Qt's animation timer at that rate.
void setupAnimationFps(QObject* parent);

} // namespace qs::launch

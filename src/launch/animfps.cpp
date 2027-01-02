// Animation frame-rate cap (local patch for ActivSpot).
//
// QS_ANIMATION_FPS_FILE names a file holding one number: how many times a
// second Qt Quick animations advance. It's applied at start and again
// whenever the file changes, so a settings slider works live. Never above
// MAX_FPS, whatever the file says. Needs QSG_RENDER_LOOP=basic -- the
// threaded loop installs its own animation driver (one step per vsync).
//
// The same number caps how often a render control window presents, which also
// covers repaints that don't come from an animation (timers, canvases, input).
#include "animfps.hpp"
#include <chrono>

#include <qabstractanimation.h>
#include <qchronotimer.h>
#include <qdir.h>
#include <qfile.h>
#include <qfileinfo.h>
#include <qfilesystemwatcher.h>
#include <qlogging.h>
#include <qnamespace.h>
#include <qobject.h>
#include <qtenvironmentvariables.h>

#include "../window/rendercontrol.hpp"

namespace qs::launch {

namespace {

constexpr int MIN_FPS = 10;
constexpr int MAX_FPS = 500;
constexpr int DEFAULT_FPS = 120; // no file

// Qt's own timer only takes whole milliseconds (120 fps -> 8 ms = 125/s).
class FpsDriver: public QAnimationDriver {
public:
	explicit FpsDriver(QObject* parent): QAnimationDriver(parent), timer(this) {
		this->timer.setTimerType(Qt::PreciseTimer);
		QObject::connect(&this->timer, &QChronoTimer::timeout, this, &QAnimationDriver::advance);
		QObject::connect(this, &QAnimationDriver::started, &this->timer, &QChronoTimer::start);
		QObject::connect(this, &QAnimationDriver::stopped, &this->timer, &QChronoTimer::stop);
	}

	void setFps(int fps) { this->timer.setInterval(std::chrono::nanoseconds(1000000000LL / fps + 1)); }

private:
	QChronoTimer timer;
};

void applyAnimationFps(FpsDriver* driver, const QString& path) {
	auto fps = DEFAULT_FPS;
	QFile file(path);
	if (file.open(QIODevice::ReadOnly)) {
		bool ok = false;
		auto value = QString::fromUtf8(file.readAll()).trimmed().toInt(&ok);
		// empty for a moment while it's being rewritten: keep the current rate
		if (!ok || value <= 0) {
			if (qs::window::WindowRenderControl::maxFps() != 0) return;
		} else fps = qBound(MIN_FPS, value, MAX_FPS);
	}

	if (fps == qs::window::WindowRenderControl::maxFps()) return;
	driver->setFps(fps);
	qs::window::WindowRenderControl::setMaxFps(fps);
	qInfo().noquote() << "Animation rate:" << fps << "fps";
}

} // namespace

void setupAnimationFps(QObject* parent) {
	auto path = qEnvironmentVariable("QS_ANIMATION_FPS_FILE");
	if (path.isEmpty()) return;
	path = QFileInfo(path).absoluteFilePath();
	auto* driver = new FpsDriver(parent);
	applyAnimationFps(driver, path);
	driver->install();

	// watch the folder too: writers that replace the file (temp + rename)
	// drop it from the watcher
	auto* watcher = new QFileSystemWatcher(parent);
	auto dir = QFileInfo(path).absolutePath();
	QDir().mkpath(dir);
	watcher->addPath(dir);
	if (QFile::exists(path)) watcher->addPath(path);
	auto reload = [watcher, driver, path]() {
		if (QFile::exists(path) && !watcher->files().contains(path)) watcher->addPath(path);
		applyAnimationFps(driver, path);
	};
	QObject::connect(watcher, &QFileSystemWatcher::fileChanged, parent, reload);
	QObject::connect(watcher, &QFileSystemWatcher::directoryChanged, parent, reload);
}

} // namespace qs::launch

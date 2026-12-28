#pragma once
#include <wpe/wpe-platform.h>

// WPEPlatform renamed this preference after the plugin's first beta.
#ifndef WPE_SETTING_DISABLE_ANIMATIONS
#define WPE_SETTING_DISABLE_ANIMATIONS WPE_SETTING_REDUCED_MOTION
#endif

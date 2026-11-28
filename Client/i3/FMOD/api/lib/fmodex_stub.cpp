/*
 * fmodex_stub.cpp
 *
 * Temporary no-op stub for FMOD Ex 4.08.04 (fmodex_vc.lib) so i3SoundDx and
 * Point Blank can build and run without audio while waiting for the official
 * FMOD Ex SDK.
 *
 * When you have the real FMOD Ex SDK, simply overwrite
 *   Client/i3/FMOD/api/lib/fmodex_vc.lib
 * with the real import library, copy fmodex.dll into Client/i3/bin/, and
 * rebuild i3SoundDx / ClientSource.
 */

#include "../inc/fmod.hpp"

#include <cstring>

namespace
{
    // Dummy non-null backing storage for FMOD_System_Create.
    static char g_dummySystem[64] = {};
}

extern "C"
{
    FMOD_RESULT F_API FMOD_Memory_Initialize(void *, int, FMOD_MEMORY_ALLOCCALLBACK, FMOD_MEMORY_REALLOCCALLBACK, FMOD_MEMORY_FREECALLBACK)
    {
        return FMOD_OK;
    }

    FMOD_RESULT F_API FMOD_Memory_GetStats(int *currentalloced, int *maxalloced)
    {
        if (currentalloced) *currentalloced = 0;
        if (maxalloced) *maxalloced = 0;
        return FMOD_OK;
    }

    FMOD_RESULT F_API FMOD_Debug_SetLevel(FMOD_DEBUGLEVEL)
    {
        return FMOD_OK;
    }

    FMOD_RESULT F_API FMOD_Debug_GetLevel(FMOD_DEBUGLEVEL *level)
    {
        if (level) *level = FMOD_DEBUG_LEVEL_NONE;
        return FMOD_OK;
    }

    FMOD_RESULT F_API FMOD_File_SetDiskBusy(int)
    {
        return FMOD_OK;
    }

    FMOD_RESULT F_API FMOD_File_GetDiskBusy(int *busy)
    {
        if (busy) *busy = 0;
        return FMOD_OK;
    }

    FMOD_RESULT F_API FMOD_System_Create(FMOD_SYSTEM **system)
    {
        if (!system) return FMOD_ERR_INVALID_PARAM;
        *system = reinterpret_cast<FMOD_SYSTEM *>(g_dummySystem);
        return FMOD_OK;
    }
}

namespace FMOD
{
    // ---- System ----
    FMOD_RESULT F_API System::release() { return FMOD_OK; }
    FMOD_RESULT F_API System::setOutput(FMOD_OUTPUTTYPE) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getOutput(FMOD_OUTPUTTYPE *output) { if (output) *output = FMOD_OUTPUTTYPE_NOSOUND; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getNumDrivers(int *numdrivers) { if (numdrivers) *numdrivers = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getDriverName(int, char *name, int namelen) { if (name && namelen > 0) name[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getDriverCaps(int, FMOD_CAPS *caps, int *minfrequency, int *maxfrequency, FMOD_SPEAKERMODE *controlpanelspeakermode)
    {
        if (caps) *caps = 0;
        if (minfrequency) *minfrequency = 0;
        if (maxfrequency) *maxfrequency = 0;
        if (controlpanelspeakermode) *controlpanelspeakermode = FMOD_SPEAKERMODE_STEREO;
        // Causes i3SoundContextFMOD::Create() to cleanly disable audio without fatal error.
        return FMOD_ERR_OUTPUT_INIT;
    }
    FMOD_RESULT F_API System::setDriver(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getDriver(int *driver) { if (driver) *driver = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setHardwareChannels(int, int, int, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setSoftwareChannels(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getSoftwareChannels(int *numsoftwarechannels) { if (numsoftwarechannels) *numsoftwarechannels = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setSoftwareFormat(int, FMOD_SOUND_FORMAT, int, int, FMOD_DSP_RESAMPLER) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getSoftwareFormat(int *samplerate, FMOD_SOUND_FORMAT *format, int *numoutputchannels, int *maxinputchannels, FMOD_DSP_RESAMPLER *resamplemethod, int *bits)
    {
        if (samplerate) *samplerate = 0;
        if (format) *format = FMOD_SOUND_FORMAT_NONE;
        if (numoutputchannels) *numoutputchannels = 0;
        if (maxinputchannels) *maxinputchannels = 0;
        if (resamplemethod) *resamplemethod = FMOD_DSP_RESAMPLER_NOINTERP;
        if (bits) *bits = 0;
        return FMOD_ERR_UNINITIALIZED;
    }
    FMOD_RESULT F_API System::setDSPBufferSize(unsigned int, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getDSPBufferSize(unsigned int *bufferlength, int *numbuffers) { if (bufferlength) *bufferlength = 0; if (numbuffers) *numbuffers = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setFileSystem(FMOD_FILE_OPENCALLBACK, FMOD_FILE_CLOSECALLBACK, FMOD_FILE_READCALLBACK, FMOD_FILE_SEEKCALLBACK, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::attachFileSystem(FMOD_FILE_OPENCALLBACK, FMOD_FILE_CLOSECALLBACK, FMOD_FILE_READCALLBACK, FMOD_FILE_SEEKCALLBACK) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setAdvancedSettings(FMOD_ADVANCEDSETTINGS *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getAdvancedSettings(FMOD_ADVANCEDSETTINGS *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setSpeakerMode(FMOD_SPEAKERMODE) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getSpeakerMode(FMOD_SPEAKERMODE *speakermode) { if (speakermode) *speakermode = FMOD_SPEAKERMODE_STEREO; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setPluginPath(const char *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::loadPlugin(const char *, FMOD_PLUGINTYPE *, int *index) { if (index) *index = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getNumPlugins(FMOD_PLUGINTYPE, int *numplugins) { if (numplugins) *numplugins = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getPluginInfo(FMOD_PLUGINTYPE, int, char *name, int namelen, unsigned int *version) { if (name && namelen > 0) name[0] = '\0'; if (version) *version = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::unloadPlugin(FMOD_PLUGINTYPE, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setOutputByPlugin(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getOutputByPlugin(int *index) { if (index) *index = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createCodec(FMOD_CODEC_DESCRIPTION *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::init(int, FMOD_INITFLAGS, void *) { return FMOD_ERR_OUTPUT_INIT; }
    FMOD_RESULT F_API System::close() { return FMOD_OK; }
    FMOD_RESULT F_API System::update() { return FMOD_OK; }
    FMOD_RESULT F_API System::set3DSettings(float, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::get3DSettings(float *d, float *dist, float *r) { if (d) *d = 1.0f; if (dist) *dist = 1.0f; if (r) *r = 1.0f; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::set3DNumListeners(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::get3DNumListeners(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::set3DListenerAttributes(int, const FMOD_VECTOR *, const FMOD_VECTOR *, const FMOD_VECTOR *, const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::get3DListenerAttributes(int, FMOD_VECTOR *, FMOD_VECTOR *, FMOD_VECTOR *, FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::set3DRolloffCallback(FMOD_3D_ROLLOFFCALLBACK) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::set3DSpeakerPosition(FMOD_SPEAKER, float, float, bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::get3DSpeakerPosition(FMOD_SPEAKER, float *x, float *y, bool *active) { if (x) *x = 0; if (y) *y = 0; if (active) *active = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setStreamBufferSize(unsigned int, FMOD_TIMEUNIT) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getStreamBufferSize(unsigned int *s, FMOD_TIMEUNIT *t) { if (s) *s = 0; if (t) *t = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getVersion(unsigned int *version) { if (version) *version = FMOD_VERSION; return FMOD_OK; }
    FMOD_RESULT F_API System::getOutputHandle(void **handle) { if (handle) *handle = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getChannelsPlaying(int *channels) { if (channels) *channels = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getHardwareChannels(int *num2d, int *num3d, int *total) { if (num2d) *num2d = 0; if (num3d) *num3d = 0; if (total) *total = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getCPUUsage(float *dsp, float *stream, float *update, float *total) { if (dsp) *dsp = 0; if (stream) *stream = 0; if (update) *update = 0; if (total) *total = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getSoundRAM(int *c, int *m, int *t) { if (c) *c = 0; if (m) *m = 0; if (t) *t = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getNumCDROMDrives(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getCDROMDriveName(int, char *d, int dl, char *s, int sl, char *dev, int devl) { if (d && dl > 0) d[0] = '\0'; if (s && sl > 0) s[0] = '\0'; if (dev && devl > 0) dev[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getSpectrum(float *, int, int, FMOD_DSP_FFT_WINDOW) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getWaveData(float *, int, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createSound(const char *, FMOD_MODE, FMOD_CREATESOUNDEXINFO *, Sound **sound) { if (sound) *sound = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createStream(const char *, FMOD_MODE, FMOD_CREATESOUNDEXINFO *, Sound **sound) { if (sound) *sound = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createDSP(FMOD_DSP_DESCRIPTION *, DSP **dsp) { if (dsp) *dsp = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createDSPByType(FMOD_DSP_TYPE, DSP **dsp) { if (dsp) *dsp = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createDSPByIndex(int, DSP **dsp) { if (dsp) *dsp = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createChannelGroup(const char *, ChannelGroup **cg) { if (cg) *cg = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createSoundGroup(const char *, SoundGroup **sg) { if (sg) *sg = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createReverb(Reverb **reverb) { if (reverb) *reverb = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::playSound(FMOD_CHANNELINDEX, Sound *, bool, Channel **channel) { if (channel) *channel = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::playDSP(FMOD_CHANNELINDEX, DSP *, bool, Channel **channel) { if (channel) *channel = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getChannel(int, Channel **channel) { if (channel) *channel = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getMasterChannelGroup(ChannelGroup **cg) { if (cg) *cg = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getMasterSoundGroup(SoundGroup **sg) { if (sg) *sg = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setReverbProperties(const FMOD_REVERB_PROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getReverbProperties(FMOD_REVERB_PROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setReverbAmbientProperties(FMOD_REVERB_PROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getReverbAmbientProperties(FMOD_REVERB_PROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getDSPHead(DSP **dsp) { if (dsp) *dsp = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::addDSP(DSP *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::lockDSP() { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::unlockDSP() { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setRecordDriver(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getRecordDriver(int *d) { if (d) *d = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getRecordNumDrivers(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getRecordDriverName(int, char *n, int nl) { if (n && nl > 0) n[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getRecordPosition(unsigned int *p) { if (p) *p = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::recordStart(Sound *, bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::recordStop() { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::isRecording(bool *r) { if (r) *r = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::createGeometry(int, int, Geometry **g) { if (g) *g = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setGeometrySettings(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getGeometrySettings(float *m) { if (m) *m = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::loadGeometry(const void *, int, Geometry **g) { if (g) *g = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setNetworkProxy(const char *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getNetworkProxy(char *p, int pl) { if (p && pl > 0) p[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setNetworkTimeout(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getNetworkTimeout(int *t) { if (t) *t = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API System::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- Sound ----
    FMOD_RESULT F_API Sound::release() { return FMOD_OK; }
    FMOD_RESULT F_API Sound::getSystemObject(System **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::lock(unsigned int, unsigned int, void **p1, void **p2, unsigned int *l1, unsigned int *l2) { if (p1) *p1 = nullptr; if (p2) *p2 = nullptr; if (l1) *l1 = 0; if (l2) *l2 = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::unlock(void *, void *, unsigned int, unsigned int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setDefaults(float, float, float, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getDefaults(float *f, float *v, float *p, int *pr) { if (f) *f = 0; if (v) *v = 0; if (p) *p = 0; if (pr) *pr = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setVariations(float, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getVariations(float *f, float *v, float *p) { if (f) *f = 0; if (v) *v = 0; if (p) *p = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::set3DMinMaxDistance(float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::get3DMinMaxDistance(float *mi, float *ma) { if (mi) *mi = 0; if (ma) *ma = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::set3DConeSettings(float, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::get3DConeSettings(float *i, float *o, float *v) { if (i) *i = 0; if (o) *o = 0; if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::set3DCustomRolloff(FMOD_VECTOR *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::get3DCustomRolloff(FMOD_VECTOR **p, int *n) { if (p) *p = nullptr; if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setSubSound(int, Sound *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getSubSound(int, Sound **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setSubSoundSentence(int *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getName(char *n, int nl) { if (n && nl > 0) n[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getLength(unsigned int *l, FMOD_TIMEUNIT) { if (l) *l = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getFormat(FMOD_SOUND_TYPE *t, FMOD_SOUND_FORMAT *f, int *c, int *b) { if (t) *t = FMOD_SOUND_TYPE_UNKNOWN; if (f) *f = FMOD_SOUND_FORMAT_NONE; if (c) *c = 0; if (b) *b = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getNumSubSounds(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getNumTags(int *n, int *u) { if (n) *n = 0; if (u) *u = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getTag(const char *, int, FMOD_TAG *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getOpenState(FMOD_OPENSTATE *o, unsigned int *p, bool *s) { if (o) *o = FMOD_OPENSTATE_ERROR; if (p) *p = 0; if (s) *s = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::readData(void *, unsigned int, unsigned int *r) { if (r) *r = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::seekData(unsigned int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setSoundGroup(SoundGroup *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getSoundGroup(SoundGroup **sg) { if (sg) *sg = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getNumSyncPoints(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getSyncPoint(int, FMOD_SYNCPOINT **p) { if (p) *p = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getSyncPointInfo(FMOD_SYNCPOINT *, char *n, int nl, unsigned int *o, FMOD_TIMEUNIT) { if (n && nl > 0) n[0] = '\0'; if (o) *o = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::addSyncPoint(unsigned int, FMOD_TIMEUNIT, const char *, FMOD_SYNCPOINT **p) { if (p) *p = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::deleteSyncPoint(FMOD_SYNCPOINT *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setMode(FMOD_MODE) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getMode(FMOD_MODE *m) { if (m) *m = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setLoopCount(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getLoopCount(int *l) { if (l) *l = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setLoopPoints(unsigned int, FMOD_TIMEUNIT, unsigned int, FMOD_TIMEUNIT) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getLoopPoints(unsigned int *s, FMOD_TIMEUNIT, unsigned int *e, FMOD_TIMEUNIT) { if (s) *s = 0; if (e) *e = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Sound::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- Channel ----
    FMOD_RESULT F_API Channel::getSystemObject(System **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::stop() { return FMOD_OK; }
    FMOD_RESULT F_API Channel::setPaused(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getPaused(bool *p) { if (p) *p = true; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setVolume(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getVolume(float *v) { if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setFrequency(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getFrequency(float *f) { if (f) *f = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setPan(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getPan(float *p) { if (p) *p = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setDelay(unsigned int, unsigned int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getDelay(unsigned int *s, unsigned int *e) { if (s) *s = 0; if (e) *e = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setSpeakerMix(float, float, float, float, float, float, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getSpeakerMix(float *fl, float *fr, float *c, float *lfe, float *bl, float *br, float *sl, float *sr) { if (fl) *fl = 0; if (fr) *fr = 0; if (c) *c = 0; if (lfe) *lfe = 0; if (bl) *bl = 0; if (br) *br = 0; if (sl) *sl = 0; if (sr) *sr = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setSpeakerLevels(FMOD_SPEAKER, float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getSpeakerLevels(FMOD_SPEAKER, float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setInputChannelMix(float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getInputChannelMix(float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setMute(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getMute(bool *m) { if (m) *m = true; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setPriority(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getPriority(int *p) { if (p) *p = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setPosition(unsigned int, FMOD_TIMEUNIT) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getPosition(unsigned int *p, FMOD_TIMEUNIT) { if (p) *p = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setReverbProperties(const FMOD_REVERB_CHANNELPROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getReverbProperties(FMOD_REVERB_CHANNELPROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setChannelGroup(ChannelGroup *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getChannelGroup(ChannelGroup **cg) { if (cg) *cg = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setCallback(FMOD_CHANNEL_CALLBACKTYPE, FMOD_CHANNEL_CALLBACK, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DAttributes(const FMOD_VECTOR *, const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DAttributes(FMOD_VECTOR *, FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DMinMaxDistance(float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DMinMaxDistance(float *mi, float *ma) { if (mi) *mi = 0; if (ma) *ma = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DConeSettings(float, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DConeSettings(float *i, float *o, float *v) { if (i) *i = 0; if (o) *o = 0; if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DConeOrientation(FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DConeOrientation(FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DCustomRolloff(FMOD_VECTOR *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DCustomRolloff(FMOD_VECTOR **p, int *n) { if (p) *p = nullptr; if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DOcclusion(float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DOcclusion(float *d, float *r) { if (d) *d = 0; if (r) *r = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DSpread(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DSpread(float *a) { if (a) *a = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DPanLevel(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DPanLevel(float *l) { if (l) *l = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::set3DDopplerLevel(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::get3DDopplerLevel(float *l) { if (l) *l = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getDSPHead(DSP **dsp) { if (dsp) *dsp = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::addDSP(DSP *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::isPlaying(bool *p) { if (p) *p = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::isVirtual(bool *v) { if (v) *v = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getAudibility(float *a) { if (a) *a = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getCurrentSound(Sound **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getSpectrum(float *, int, int, FMOD_DSP_FFT_WINDOW) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getWaveData(float *, int, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getIndex(int *i) { if (i) *i = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setMode(FMOD_MODE) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getMode(FMOD_MODE *m) { if (m) *m = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setLoopCount(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getLoopCount(int *l) { if (l) *l = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setLoopPoints(unsigned int, FMOD_TIMEUNIT, unsigned int, FMOD_TIMEUNIT) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getLoopPoints(unsigned int *s, FMOD_TIMEUNIT, unsigned int *e, FMOD_TIMEUNIT) { if (s) *s = 0; if (e) *e = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Channel::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- ChannelGroup ----
    FMOD_RESULT F_API ChannelGroup::release() { return FMOD_OK; }
    FMOD_RESULT F_API ChannelGroup::getSystemObject(System **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::setVolume(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getVolume(float *v) { if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::setPitch(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getPitch(float *p) { if (p) *p = 1.0f; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::setPaused(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getPaused(bool *p) { if (p) *p = true; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::setMute(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getMute(bool *m) { if (m) *m = true; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::stop() { return FMOD_OK; }
    FMOD_RESULT F_API ChannelGroup::overrideVolume(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::overrideFrequency(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::overridePan(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::overrideReverbProperties(const FMOD_REVERB_CHANNELPROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::override3DAttributes(const FMOD_VECTOR *, const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::overrideSpeakerMix(float, float, float, float, float, float, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::addGroup(ChannelGroup *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getNumGroups(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getGroup(int, ChannelGroup **g) { if (g) *g = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getParentGroup(ChannelGroup **g) { if (g) *g = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getDSPHead(DSP **dsp) { if (dsp) *dsp = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::addDSP(DSP *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getName(char *n, int nl) { if (n && nl > 0) n[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getNumChannels(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getChannel(int, Channel **c) { if (c) *c = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getSpectrum(float *, int, int, FMOD_DSP_FFT_WINDOW) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getWaveData(float *, int, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API ChannelGroup::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- SoundGroup ----
    FMOD_RESULT F_API SoundGroup::release() { return FMOD_OK; }
    FMOD_RESULT F_API SoundGroup::getSystemObject(System **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::setMaxAudible(int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getMaxAudible(int *m) { if (m) *m = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::setMaxAudibleBehavior(FMOD_SOUNDGROUP_BEHAVIOR) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getMaxAudibleBehavior(FMOD_SOUNDGROUP_BEHAVIOR *b) { if (b) *b = FMOD_SOUNDGROUP_BEHAVIOR_FAIL; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::setMuteFadeSpeed(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getMuteFadeSpeed(float *s) { if (s) *s = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::setVolume(float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getVolume(float *v) { if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::stop() { return FMOD_OK; }
    FMOD_RESULT F_API SoundGroup::getName(char *n, int nl) { if (n && nl > 0) n[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getNumSounds(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getSound(int, Sound **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getNumPlaying(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API SoundGroup::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- DSP ----
    FMOD_RESULT F_API DSP::release() { return FMOD_OK; }
    FMOD_RESULT F_API DSP::getSystemObject(System **s) { if (s) *s = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::addInput(DSP *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::disconnectFrom(DSP *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::disconnectAll(bool, bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::remove() { return FMOD_OK; }
    FMOD_RESULT F_API DSP::getNumInputs(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getNumOutputs(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getInput(int, DSP **d) { if (d) *d = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getOutput(int, DSP **d) { if (d) *d = nullptr; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setInputMix(int, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getInputMix(int, float *v) { if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setInputLevels(int, FMOD_SPEAKER, float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getInputLevels(int, FMOD_SPEAKER, float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setOutputMix(int, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getOutputMix(int, float *v) { if (v) *v = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setOutputLevels(int, FMOD_SPEAKER, float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getOutputLevels(int, FMOD_SPEAKER, float *, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setActive(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getActive(bool *a) { if (a) *a = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setBypass(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getBypass(bool *b) { if (b) *b = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::reset() { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setParameter(int, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getParameter(int, float *v, char *vs, int vsl) { if (v) *v = 0; if (vs && vsl > 0) vs[0] = '\0'; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getNumParameters(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getParameterInfo(int, char *n, char *l, char *d, int dl, float *mi, float *ma) { if (n) n[0] = '\0'; if (l) l[0] = '\0'; if (d && dl > 0) d[0] = '\0'; if (mi) *mi = 0; if (ma) *ma = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::showConfigDialog(void *, bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getInfo(char *n, unsigned int *v, int *c, int *cw, int *ch) { if (n) n[0] = '\0'; if (v) *v = 0; if (c) *c = 0; if (cw) *cw = 0; if (ch) *ch = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getType(FMOD_DSP_TYPE *t) { if (t) *t = FMOD_DSP_TYPE_UNKNOWN; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setDefaults(float, float, float, int) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getDefaults(float *f, float *v, float *p, int *pr) { if (f) *f = 0; if (v) *v = 0; if (p) *p = 0; if (pr) *pr = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API DSP::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- Geometry ----
    FMOD_RESULT F_API Geometry::release() { return FMOD_OK; }
    FMOD_RESULT F_API Geometry::addPolygon(float, float, bool, int, const FMOD_VECTOR *, int *idx) { if (idx) *idx = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getNumPolygons(int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getMaxPolygons(int *mp, int *mv) { if (mp) *mp = 0; if (mv) *mv = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getPolygonNumVertices(int, int *n) { if (n) *n = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setPolygonVertex(int, int, const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getPolygonVertex(int, int, FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setPolygonAttributes(int, float, float, bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getPolygonAttributes(int, float *d, float *r, bool *ds) { if (d) *d = 0; if (r) *r = 0; if (ds) *ds = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setActive(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getActive(bool *a) { if (a) *a = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setRotation(const FMOD_VECTOR *, const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getRotation(FMOD_VECTOR *, FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setPosition(const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getPosition(FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setScale(const FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getScale(FMOD_VECTOR *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::save(void *, int *s) { if (s) *s = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Geometry::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }

    // ---- Reverb ----
    FMOD_RESULT F_API Reverb::release() { return FMOD_OK; }
    FMOD_RESULT F_API Reverb::set3DAttributes(const FMOD_VECTOR *, float, float) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::get3DAttributes(FMOD_VECTOR *, float *mi, float *ma) { if (mi) *mi = 0; if (ma) *ma = 0; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::setProperties(const FMOD_REVERB_PROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::getProperties(FMOD_REVERB_PROPERTIES *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::setActive(bool) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::getActive(bool *a) { if (a) *a = false; return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::setUserData(void *) { return FMOD_ERR_UNINITIALIZED; }
    FMOD_RESULT F_API Reverb::getUserData(void **u) { if (u) *u = nullptr; return FMOD_ERR_UNINITIALIZED; }
}

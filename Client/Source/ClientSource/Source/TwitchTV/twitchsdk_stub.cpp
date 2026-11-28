// Stub implementation of the Twitch Broadcasting SDK (twitchsdk_32_*.lib).
// The real Twitch SDK binaries are not part of this repository, and the
// Twitch broadcasting service this SDK talked to has been shut down.
// Every call reports TTV_EC_NOT_INITIALIZED so the in-game Twitch features
// simply stay disabled. Replace with the real library if you have it.
//
// Generated from include/twitchsdk.h.

#include "pch.h"
#include "twitchsdk.h"

TTV_ErrorCode TTV_Init(const TTV_MemCallbacks* memCallbacks, const char* clientID, const wchar_t* dllPath)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetDefaultParams(TTV_VideoParams* videoParams)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetMaxResolution(uint maxKbps, uint frameRate, float bitsPerPixel, float aspectRatio, uint* width, uint* height)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_PollTasks()
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_RequestAuthToken(const TTV_AuthParams* authParams, uint32_t flags, TTV_TaskCallback callback, void* userData, TTV_AuthToken* authToken)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_ImplicitGrantAuthToken(const char* clientId, const char* port, const char* successRedirect, const char* failureRedirect, uint32_t flags, TTV_TaskCallback callback, void* userData, TTV_AuthToken* authToken)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_Login(const TTV_AuthToken* authToken, TTV_TaskCallback callback, void* userData, TTV_ChannelInfo* channelInfo)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetIngestServers(const TTV_AuthToken* authToken, TTV_TaskCallback callback, void* userData, TTV_IngestList* ingestList)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_FreeIngestList(TTV_IngestList* ingestList)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_Start(const TTV_VideoParams* videoParams, const TTV_AudioParams* audioParams, const TTV_IngestServer* ingestServer, uint32_t flags, TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SubmitVideoFrame(const uint8_t* frameBuffer, TTV_BufferUnlockCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SubmitVideoFrameWithTimeStamp(const uint8_t* frameBuffer, TTV_BufferUnlockCallback callback, uint64_t timeStamp, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

uint64_t TTV_GetCurrentTimeStamp()
{
	return 0;
}

TTV_ErrorCode TTV_SubmitAudioSamples(const int16_t* samplesBuffer, uint numSamples)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SendActionMetaData(const TTV_AuthToken* authToken, const char* name, uint64_t streamTime, const char* humanDescription, const char* data, TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SendStartSpanMetaData(const TTV_AuthToken* authToken, const char* name, uint64_t streamTime, unsigned long* sequenceId, const char* humanDescription, const char* data, TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SendEndSpanMetaData(const TTV_AuthToken* authToken, const char* name, uint64_t streamTime, unsigned long sequenceId, const char* humanDescription, const char* data, TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SetStreamInfo(const TTV_AuthToken* authToken, const char* channel, const TTV_StreamInfoForSetting* streamInfoToSet, TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetUserInfo(const TTV_AuthToken* authToken, TTV_TaskCallback callback, void* userData, TTV_UserInfo* userInfo)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetStreamInfo(const TTV_AuthToken* authToken, TTV_TaskCallback callback, void* userData, const char* channel, TTV_StreamInfo* streamInfo)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetArchivingState(const TTV_AuthToken* authToken, TTV_TaskCallback callback, void* userData, TTV_ArchivingState* archivingState)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_RunCommercial(const TTV_AuthToken* authToken, TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetGameLiveStreams(const char* gameName, uint limit, uint offset, TTV_TaskCallback callback, void* userData, TTV_LiveGameStreamList* gameStreamList)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_FreeGameLiveStreamList(TTV_LiveGameStreamList* gameStreamList)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetVolume(TTV_AudioDeviceType device, float* volume)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SetVolume(TTV_AudioDeviceType device, float volume)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_PauseVideo()
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_Stop(TTV_TaskCallback callback, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_Shutdown()
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SetTraceLevel(TTV_MessageLevel traceLevel)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SetTraceChannelLevel(const char* channel, TTV_MessageLevel traceLevel)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_SetTraceOutput(const wchar_t* outputFileName)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_RegisterStatsCallback(TTV_StatCallback callback)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_RemoveStatsCallback(TTV_StatCallback callback)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_PollStats()
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetGameNameList(const char* str, TTV_TaskCallback callback, TTV_GameInfoList* gameList, void* userData)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_FreeGameNameList(TTV_GameInfoList* gameList)
{
	return TTV_EC_NOT_INITIALIZED;
}

TTV_ErrorCode TTV_GetStreamTime(uint64_t* timeMs)
{
	return TTV_EC_NOT_INITIALIZED;
}

ttv::ISDKManager* TTV_GetSDKManager()
{
	return nullptr;
}

bool TTV_DiscardSDKManager()
{
	return false;
}

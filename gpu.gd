extends RefCounted
## Questions about the graphics card. Kept apart because the browser version has no RenderingDevice, and a script that names it would not load there.
static func weak() -> bool: var n := RenderingServer.get_video_adapter_name().to_lower(); return RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU] and not "apple" in n and not "arc" in n
static func strong() -> bool: return RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
static func fog() -> bool: var rd := RenderingServer.get_rendering_device(); return rd != null and (not rd.has_feature(RenderingDevice.SUPPORTS_IMAGE_ATOMIC_32_BIT) or rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R32_UINT, RenderingDevice.TEXTURE_USAGE_STORAGE_ATOMIC_BIT))

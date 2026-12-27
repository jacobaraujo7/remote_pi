  // EGL textures bypass the CPU buffer. Map only the requested frame and
  // copy it before WPE releases it. WPE returns tightly packed Cairo ARGB32.
  uint32_t width = 0;
  uint32_t height = 0;
  std::vector<uint8_t> argb_data;
  {
    std::lock_guard<std::mutex> lock(wpe_buffer_mutex_);
    if (current_buffer_ && current_egl_image_) {
      g_autoptr(GError) error = nullptr;
      GBytes* bytes = wpe_buffer_import_to_pixels(current_buffer_, &error);
      if (bytes) {
        width = current_buffer_width_;
        height = current_buffer_height_;
        const auto size = static_cast<size_t>(width) * height * 4;
        const auto* pixels = static_cast<const uint8_t*>(g_bytes_get_data(bytes, nullptr));
        if (pixels && size && g_bytes_get_size(bytes) == size) {
          argb_data.assign(pixels, pixels + size);
        }
      }
    }
  }
  if (argb_data.empty()) {
    const size_t size = GetPixelBufferSize(&width, &height);
    argb_data.resize(size);
    if (!size || !CopyPixelBufferTo(argb_data.data(), size, &width, &height)) {
      callback(std::nullopt);
      return;
    }
    for (size_t i = 0; i + 3 < size; i += 4) {
      std::swap(argb_data[i], argb_data[i + 2]);
    }
  }

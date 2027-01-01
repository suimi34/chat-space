require "zlib"

module ImageFiles
  # ImageMagickで実際の画像を作り、ブラウザからの投稿と同じ形にする
  def uploaded_image(format, filename: "photo.#{format}", size: "300x200", frames: 1)
    file = Tempfile.new(["image", File.extname(filename)], binmode: true)
    MiniMagick.convert do |convert|
      convert.size size
      frames.times { |i| convert << (i.even? ? "xc:red" : "xc:blue") }
      convert << "#{format}:#{file.path}"
    end
    uploaded(file, filename)
  end

  def uploaded_content(content, filename:)
    file = Tempfile.new(["content", File.extname(filename)], binmode: true)
    file.write(content)
    file.flush
    uploaded(file, filename)
  end

  # 中身は小さいまま、ヘッダーの縦横だけが大きいPNG
  def png_claiming(width, height)
    content = File.binread(uploaded_image("png", size: "1x1").path)
    header = "IHDR".b + [width, height].pack("N2") + content[24, 5]
    content[12, 21] = header + [Zlib.crc32(header)].pack("N")
    uploaded_content(content, filename: "large.png")
  end

  private

  def uploaded(file, filename)
    Rack::Test::UploadedFile.new(file.path, "image/png", true, original_filename: filename)
  end
end

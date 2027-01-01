# 投稿された画像を検証し、縮小する。
# 上限は、本番（メモリ512MB、Pumaが約165MBを使用）での実測をもとに決めている。
class ImageUpload
  CONTENT_TYPES = {
    "image/jpeg" => "jpeg",
    "image/png" => "png",
    "image/gif" => "gif",
    "image/webp" => "webp"
  }.freeze
  MAX_BYTES = 10.megabytes
  MAX_PIXELS = 15_000_000
  # JPEGは縮小しながら読み込めるため、大きな画像でもメモリをあまり使わない
  MAX_JPEG_PIXELS = 50_000_000
  SIZE = "100x100".freeze
  LIMITS = %w[-limit memory 256MiB -limit map 0 -limit disk 0].freeze
  # 同時に処理するとメモリが足りなくなるため、1件ずつ処理する
  LOCK = Mutex.new

  attr_reader :error, :content_type

  def initialize(file)
    @file = file
  end

  # 検証して縮小する。失敗したらfalseを返し、errorに理由を入れる
  def process
    @error = find_error
    return false if @error

    LOCK.synchronize { pixels > max_pixels ? @error = "画像の縦横が大きすぎます。" : resize }
    @error.nil?
  rescue MiniMagick::Error
    @error = "画像を読み込めませんでした。"
    false
  end

  def path
    @file.tempfile.path
  end

  def original_filename
    @file.original_filename
  end

  private

  def find_error
    return "画像を読み込めませんでした。" unless @file.respond_to?(:tempfile)
    return "画像は10MBまで投稿できます。" if @file.size > MAX_BYTES

    # 拡張子やブラウザの申告は偽装できるため、ファイルの中身だけで判定する
    @content_type = File.open(path, "rb") { |io| Marcel::MimeType.for(io) }
    "画像はJPEG、PNG、GIF、WebPのみ投稿できます。" unless CONTENT_TYPES.key?(@content_type)
  end

  def max_pixels
    content_type == "image/jpeg" ? MAX_JPEG_PIXELS : MAX_PIXELS
  end

  # アニメーションは全コマの合計
  def pixels
    output = MiniMagick.identify do |identify|
      identify.merge! ["-ping", *LIMITS, "-format", "%w %h\n", source]
    end
    output.lines.sum { |line| line.split.map(&:to_i).inject(:*) }
  end

  def resize
    MiniMagick.convert do |convert|
      convert.merge! [*LIMITS, "-define", "jpeg:size=200x200", source, "-resize", SIZE, source]
    end
  end

  # 形式を明示し、ImageMagickに別の形式として解釈させない
  def source
    "#{CONTENT_TYPES.fetch(content_type)}:#{path}"
  end
end

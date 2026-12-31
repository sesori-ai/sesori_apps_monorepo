import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("FilePreviewResponse", () {
    test("tags each outcome with its wire type", () {
      expect(
        const FilePreviewResponse.tooLarge(byteLength: 21000000).toJson(),
        {"type": "too_large", "byteLength": 21000000},
      );
      expect(const FilePreviewResponse.text(content: "a").toJson(), {"type": "text", "content": "a"});
      expect(const FilePreviewResponse.pdf(base64: "AA==").toJson(), {"type": "pdf", "base64": "AA=="});
      expect(
        const FilePreviewResponse.video(base64: "AA==").toJson(),
        {"type": "video", "base64": "AA=="},
      );
    });

    test("reads an image preview", () {
      expect(
        FilePreviewResponse.fromJson({"type": "image", "mime": "image/png", "base64": "AA==", "byteLength": 1}),
        const FilePreviewResponse.image(mime: "image/png", base64: "AA==", byteLength: 1),
      );
    });

    test("reads a too large file without a size, from an older bridge", () {
      expect(FilePreviewResponse.fromJson({"type": "too_large"}), const FilePreviewResponse.tooLarge(byteLength: null));
    });

    test("ignores a field it does not know, as an older app does with the size", () {
      expect(FilePreviewResponse.fromJson({"type": "missing", "byteLength": 1}), const FilePreviewResponse.missing());
    });
  });

  test("FilePartResponse tags each outcome with its wire type", () {
    const part = FilePartResponse.part(base64: "AA==", byteLength: 9, changeMark: "9-1");
    expect(part.toJson(), {"type": "part", "base64": "AA==", "byteLength": 9, "changeMark": "9-1"});
    expect(FilePartResponse.fromJson(part.toJson()), part);
    expect(const FilePartResponse.withinLimit().toJson(), {"type": "within_limit"});
    expect(const FilePartResponse.missing().toJson(), {"type": "missing"});
    expect(const FilePartResponse.unsupported().toJson(), {"type": "unsupported"});
    expect(const FilePartResponse.denied().toJson(), {"type": "denied"});
  });

  group("FilePreviewRequest", () {
    test("reads a request without acceptsPdf, from an older app, as not accepting PDFs", () {
      expect(FilePreviewRequest.fromJson({"path": "/a.pdf"}), const FilePreviewRequest(path: "/a.pdf"));
      expect(const FilePreviewRequest(path: "/a.pdf").acceptsPdf, isFalse);
    });

    test("reads a request without acceptsVideo, from an older app, as not accepting videos", () {
      expect(FilePreviewRequest.fromJson({"path": "/a.mp4"}).acceptsVideo, isFalse);
    });
  });
}

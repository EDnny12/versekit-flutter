import Foundation
import Testing
@testable import Runner

struct RunnerTests {
  @Test func removesOnlyPickerFilesDirectlyInsideTemporaryDirectory() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let picker = root.appendingPathComponent("image_picker_test.jpg")
    let other = root.appendingPathComponent("other.jpg")
    let nested = root.appendingPathComponent("nested", isDirectory: true)
    try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
    let nestedPicker = nested.appendingPathComponent("image_picker_nested.jpg")
    for url in [picker, other, nestedPicker] { try Data([1]).write(to: url) }
    let symlink = root.appendingPathComponent("image_picker_link.jpg")
    try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: other)
    for url in [other, nestedPicker, symlink] {
      FindingPhotoTemporaryFiles.removePickerFile(url.path, temporaryDirectory: root.path)
      #expect(FileManager.default.fileExists(atPath: url.path))
    }
    FindingPhotoTemporaryFiles.removePickerFile(picker.path, temporaryDirectory: root.path)
    #expect(!FileManager.default.fileExists(atPath: picker.path))
  }
}

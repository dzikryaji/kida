import Testing
@testable import Kida


@Suite("Object label normalization")
struct ObjectLabelNormalizerTests {
    @Test("Given current aliases and noisy labels, when normalized, then committed mappings remain stable")
    func aliasMatrix() {
        let cases = [
            ("Coffee_MUG", "cup"),
            ("water bottle, blue", "bottle"),
            ("COMIC BOOK", "book"),
            ("smartphone", "phone"),
            ("custom_object, alternate", "custom object"),
            ("   ", "object"),
        ]

        for (input, expected) in cases {
            #expect(ObjectLabelNormalizer.normalize(input) == expected)
        }
    }
}

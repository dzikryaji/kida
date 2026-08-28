import UIKit

/// UIKit stays at the application/infrastructure edge while scan-domain models
/// carry this opaque payload type.
struct CapturedImagePayload: @unchecked Sendable {
    let image: UIImage

    nonisolated init(image: UIImage) {
        self.image = image
    }
}


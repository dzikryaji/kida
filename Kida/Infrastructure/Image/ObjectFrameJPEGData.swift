import Foundation
import UIKit


enum ObjectFrameJPEGData {
    static func make(
        from detectedObject: DetectedObject,
        maxDimension: CGFloat = 896,
        compressionQuality: CGFloat = 0.76
    ) -> Data? {
        guard let image = detectedObject.capturedImage else {
            return nil
        }

        let normalizedImage = normalized(image.image)
        let resizedImage = resized(normalizedImage, maxDimension: maxDimension)
        return resizedImage.jpegData(compressionQuality: compressionQuality)
    }

    private static func normalized(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else {
            return image
        }

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let currentMaxDimension = max(image.size.width, image.size.height)
        guard currentMaxDimension > maxDimension else {
            return image
        }

        let scale = maxDimension / currentMaxDimension
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

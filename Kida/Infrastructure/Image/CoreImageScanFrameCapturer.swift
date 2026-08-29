import CoreImage
import CoreVideo
import UIKit


struct CoreImageScanFrameCapturer: ScanFrameCapturing {
    func capture(from pixelBuffer: PixelBufferReference) -> CapturedScanFrame {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer.value)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            return CapturedScanFrame(image: nil, jpegData: nil)
        }

        // Camera buffers in the portrait scan flow are right-oriented.
        let image = UIImage(cgImage: cgImage, scale: 1, orientation: .right)
        return CapturedScanFrame(
            image: CapturedImagePayload(image: image),
            jpegData: image.jpegData(compressionQuality: 0.82)
        )
    }
}

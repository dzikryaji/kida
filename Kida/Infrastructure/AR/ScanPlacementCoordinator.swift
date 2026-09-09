import ARKit
import RealityKit


@MainActor
final class ScanPlacementCoordinator {
    private let service: ARPlacementServicing

    init(service: ARPlacementServicing) {
        self.service = service
    }

    func place(at point: CGPoint, in arView: ARView) -> AnchorEntity? {
        guard let transform = service.resolvePlacementTransform(for: point, in: arView) else {
            return nil
        }

        return service.placeAnchor(at: transform, in: arView)
    }
}

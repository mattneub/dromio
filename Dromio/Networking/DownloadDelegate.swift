import Foundation

/// Class that functions as a delegate for the Networker's download task. It observes the progress of the
/// task and forwards each update to the Networker, where it can be subscribed to.
///
final class DownloadDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
        guard let url = task.originalRequest?.url else {
            return
        }
        guard let id = URLComponents(
            url: url,
            resolvingAgainstBaseURL: false
        )?.queryItems?.first(where: { $0.name == "id" })?.value else {
            return
        }
        // drum-roll please... adopt the new ProgressManager!
        let manager = ProgressManager(totalCount: 1)
        manager.assign(count: 1, to: task.progress)
        let observations = Observations { manager.fractionCompleted }
        Task.immediate {
            for await fraction in observations {
                await services.networker.doProgress(id: id, fraction: fraction)
                // I have no idea if this is needed but I don't see what harm it can do
                if fraction >= 1 {
                    withUnsafeCurrentTask { task in
                        task?.cancel()
                    }
                    break
                }
            }
        }
    }
}


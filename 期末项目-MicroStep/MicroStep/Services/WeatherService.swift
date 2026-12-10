import Foundation

/// 环境数据（温度 / 湿度 / 空气质量）。用来让建议「看天气说话」。
struct WeatherSnapshot: Equatable {
    var temperature: Double
    var humidity: Double
    var aqi: Int?
    var fetchedAt: Date
    var isLive: Bool
}

/// 并发拉取两个公开接口，带内存缓存。
///
/// - 两个请求用 `TaskGroup` 同时发出，总耗时约为较快一个；
/// - 任何一个失败都不影响另一个，最终返回部分数据；
/// - 全部失败时返回内置占位值（`isLive = false`），演示现场没网也能继续。
actor WeatherService {
    static let shared = WeatherService()

    private struct CacheEntry {
        var snapshot: WeatherSnapshot
        var storedAt: Date
    }

    private var cache: [String: CacheEntry] = [:]
    private let ttl: TimeInterval = 10 * 60

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 6
        configuration.timeoutIntervalForResource = 10
        return URLSession(configuration: configuration)
    }()

    func snapshot(latitude: Double = 31.2304, longitude: Double = 121.4737) async -> WeatherSnapshot {
        let key = String(format: "%.3f,%.3f", latitude, longitude)
        if let entry = cache[key], Date().timeIntervalSince(entry.storedAt) < ttl {
            return entry.snapshot
        }

        async let weather = fetchWeather(latitude: latitude, longitude: longitude)
        async let air = fetchAirQuality(latitude: latitude, longitude: longitude)
        let (weatherResult, airResult) = await (weather, air)

        let live = weatherResult != nil
        let snapshot = WeatherSnapshot(
            temperature: weatherResult?.temperature ?? 24,
            humidity: weatherResult?.humidity ?? 55,
            aqi: airResult,
            fetchedAt: Date(),
            isLive: live
        )
        cache[key] = CacheEntry(snapshot: snapshot, storedAt: Date())
        return snapshot
    }

    private func fetchWeather(latitude: Double, longitude: Double) async -> (temperature: Double, humidity: Double)? {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(latitude)"),
            URLQueryItem(name: "longitude", value: "\(longitude)"),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m"),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        guard let url = components.url else { return nil }
        struct Response: Decodable {
            struct Current: Decodable {
                let temperature_2m: Double
                let relative_humidity_2m: Double
            }
            let current: Current
        }
        do {
            let (data, response) = try await session.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(Response.self, from: data)
            return (decoded.current.temperature_2m, decoded.current.relative_humidity_2m)
        } catch {
            return nil
        }
    }

    private func fetchAirQuality(latitude: Double, longitude: Double) async -> Int? {
        var components = URLComponents(string: "https://air-quality-api.open-meteo.com/v1/air-quality")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(latitude)"),
            URLQueryItem(name: "longitude", value: "\(longitude)"),
            URLQueryItem(name: "current", value: "us_aqi"),
        ]
        guard let url = components.url else { return nil }
        struct Response: Decodable {
            struct Current: Decodable {
                let us_aqi: Double
            }
            let current: Current
        }
        do {
            let (data, response) = try await session.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(Response.self, from: data)
            return Int(decoded.current.us_aqi.rounded())
        } catch {
            return nil
        }
    }
}

import Foundation
import CatalogFiles

/// Decodes a JSON fixture with the shared settings.
func decode<T: Decodable>(_ type: T.Type, from json: String) throws -> T {
  try CatalogCoding.makeDecoder().decode(type, from: Data(json.utf8))
}

/// Encodes and decodes with the shared settings.
func roundTrip<T: Codable>(_ value: T) throws -> T {
  let data = try CatalogCoding.makeEncoder().encode(value)
  return try CatalogCoding.makeDecoder().decode(T.self, from: data)
}

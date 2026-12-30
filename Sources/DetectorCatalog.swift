
import Foundation

enum CatalogError: Error { case invalidIndex, duplicateIndex, invalidRule, invalidPattern }
enum DetectorCatalog {
    private struct Rule: Decodable {
        struct Trigger: Decodable {
            let urlFilter: String
            let resourceType: [String]
            enum CodingKeys: String, CodingKey { case urlFilter="url-filter", resourceType="resource-type" }
        }
        struct Action: Decodable {let type: String}
        let trigger: Trigger
        let action: Action
    }
    private struct Entry: Decodable {let vendor:String; let ruleIndex:Int}
    static func load(rules: Data,catalog: Data) throws -> [DetectorRule] {
        let allRules=try JSONDecoder().decode([Rule].self,from:rules)
        let entries=try JSONDecoder().decode([Entry].self,from:catalog)
        var labels:[Int:String]=[:]
        for entry in entries {
            guard allRules.indices.contains(entry.ruleIndex), !entry.vendor.isEmpty else {throw CatalogError.invalidIndex}
            guard labels[entry.ruleIndex] == nil else {throw CatalogError.duplicateIndex}
            labels[entry.ruleIndex]=entry.vendor
        }
        return try allRules.enumerated().compactMap { i,rule in
            guard rule.action.type=="block",rule.trigger.resourceType==["image"] else {throw CatalogError.invalidRule}
            let exp=rule.trigger.urlFilter
            // Do not count the integration probe as a production tracker.
            if exp.contains("pxlquiet-test/") {return nil}
            guard (try? NSRegularExpression(pattern:exp,options:.caseInsensitive)) != nil else {throw CatalogError.invalidPattern}
            return DetectorRule(vendor:labels[i] ?? "Known rule (unlabelled)",expression:exp)
        }
    }
}

import Foundation
import MailKit

@objc(PxlQuietRuleProvider)
final class RuleProvider: NSObject, MEContentBlocker {
    func contentRulesJSON() -> Data {
        guard let url = Bundle(for: RuleProvider.self).url(forResource: "rules", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return Data("[]".utf8)
        }
        return data
    }
}

@objc(PxlQuietExtension)
final class PxlQuietExtension: NSObject, MEExtension {
    func handlerForContentBlocker() -> any MEContentBlocker {
        RuleProvider()
    }
}

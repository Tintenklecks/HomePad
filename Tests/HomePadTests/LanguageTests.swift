import Foundation
import Testing

@testable import HomePad

struct LanguageTests {
  @Test func catalog() throws {
    #expect(Language.catalog.count > 300)
    for (key, translations) in Language.catalog {
      #expect(Set(translations.keys) == ["en", "fr", "it"])
      for language in Language.allCases {
        let text = language.text(key)
        #expect(!text.isEmpty)
        #expect(text.components(separatedBy: "%@").count == key.components(separatedBy: "%@").count)
      }
    }
    #expect(Language.en.text("Zugriffe") == "Access")
    #expect(Language.de.text("Zugriffe") == "Zugriffe")
    #expect(Language.fr.text("Zugriffe") == "Accès")
    #expect(Language.it.text("Zugriffe") == "Accessi")
    #expect(Language.it.text("HomePad") == "HomePad")
  }
}

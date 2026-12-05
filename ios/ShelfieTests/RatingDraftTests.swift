import Testing

@testable import Shelfie

struct RatingDraftTests {

  @Test
  func setProducesAPayload() {
    var draft = RatingDraft()
    draft.set(8.5)

    #expect(draft.value == 8.5)
    #expect(draft.payload == 8.5)
  }

  @Test
  func clearProducesNilAndDoesNotBecomeZero() {
    var draft = RatingDraft()
    draft.set(8.5)
    draft.clear()

    #expect(draft.hasRating == false)
    #expect(draft.payload == nil)
  }

  @Test
  func zeroIsAValidExplicitRating() {
    var draft = RatingDraft()
    draft.set(0)

    #expect(draft.payload == 0)
  }
}

# Information Architecture

Load when working on navigation, taxonomy, labeling, categorization, search/filter/sort,
findability, or when content has outgrown its current structure.

IA decides **structure and labels**. The content role decides **final phrasing**.
The UI implementation role decides **which navigation component renders it**.

**Contents** — 1. The four systems · 2. Organization schemes · 3. Organization structures ·
4. Labeling systems · 5. Navigation systems · 6. Information scent and foraging ·
7. Search / browse / filter / sort · 8. Metadata and vocabularies · 9. Findability vs
discoverability · 10. Validating IA (card sort, tree test) · 11. Anti-patterns

---

## 1. The four systems

Every IA is composed of four interacting systems (Rosenfeld & Morville). A problem in
one is routinely misdiagnosed as a problem in another.

| System | Question it answers | Symptom when broken |
|---|---|---|
| **Organization** | How is content grouped and structured? | "Why is this in here?" |
| **Labeling** | What do we call things? | Users hesitate at a menu, or pick wrong repeatedly |
| **Navigation** | How do users move through it? | Users backtrack, use search as a workaround |
| **Search** | How do users find a known item? | Zero-result rates; queries for things that exist |

Search for content also present in navigation can indicate weak labels or organization,
or simply an efficient known-item strategy. Investigate task success and user expectations
before diagnosing a navigation problem or choosing a search-engine change.

---

## 2. Organization schemes

### Exact schemes — unambiguous, no interpretation required
Alphabetical · chronological · geographical · numerical.
Best when the user already knows the item's name or value. Useless for exploration
and for "I'll know it when I see it."

### Ambiguous schemes — require judgment, and deliver far more value
- **Topical** — by subject. Powerful, hardest to get right; boundaries are contested.
- **Task-oriented** — by what the user is doing. Strong for products with a small
  number of high-frequency jobs.
- **Audience-oriented** — by who the user is. Only viable when users self-identify
  confidently and unambiguously. Fails when people belong to several audiences.
- **Metaphor-driven** — by analogy to a familiar domain. High learnability, low
  ceiling; the metaphor eventually breaks and constrains the product.

**Prefer a predictable organizing scheme for peer content categories.** A menu reading
`Products · Recent · For Beginners · Settings` mixes several bases and may leave users
unsure where an item belongs. Check labels, overlap, and expected tasks.

Hybrid navigation can work within or across levels when its roles are clear: content
sections can coexist with Search, Recents, or Settings. Do not treat utility destinations
as competing taxonomy categories or reject an established platform pattern by rule.

---

## 3. Organization structures

| Structure | Shape | Best for |
|---|---|---|
| **Hierarchy** | Parent/child tree | Most product navigation; matches user expectations |
| **Database / faceted** | Records with attributes, filtered on demand | Large, homogeneous collections (catalogs, inventories, lists) |
| **Hypertext** | Associative cross-links | Related content, discovery, "see also" |
| **Sequential** | Ordered steps | Wizards, checkout, onboarding, guided flows |

**Breadth vs depth.** Broad-and-shallow generally beats narrow-and-deep for findability:
each additional level multiplies the chance of a wrong turn, and users abandon after
two or three failures. Prefer wide top levels with clear scent over elegant deep trees.
Depth beyond ~3 levels needs justification.

**Faceted classification** — the right answer when items have multiple independent
attributes (category, price, date, owner, status). Facets let users approach
from whichever attribute they happen to know, instead of forcing one canonical path.
Requires clean, consistently applied metadata; degrades badly without it.

---

## 4. Labeling systems

Labels are the interface to the taxonomy. They carry more of the navigation burden
than the structure does.

**Consistency dimensions** — audit all six:
1. **Style** — capitalization, punctuation, tone (delegate the final form to the content role).
2. **Presentation** — same visual treatment for same-level labels.
3. **Syntax** — all nouns, or all verbs; never mixed within a set.
4. **Granularity** — labels at one level cover comparable scope. `Profile · Settings ·
   Change notification sound` is broken granularity.
5. **Comprehensiveness** — the set covers the domain without conspicuous gaps.
6. **Audience** — one vocabulary, matched to the user, not to internal teams.

**Rules**
- Use the users' words, sourced from research, support tickets, and search logs — not
  the team's internal vocabulary and not the database table names.
- Never let a label be the only explanation of a non-obvious category.
- Avoid vague catch-all content categories such as **"Other" / "Misc"** when a meaningful
  classification is possible. **"More"** can be an overflow control, not a category;
  weigh its discoverability cost and keep frequent destinations readily accessible.
- Icon-only labels are for a small set of universally-learned symbols. Everything else
  needs a text label; ambiguous icons are worse than no icon.

---

## 5. Navigation systems

**Types**
- **Global** — present everywhere; defines the product's top-level model.
- **Local** — navigation within a section.
- **Contextual** — inline links to related items ("see also," "related items").
- **Supplemental** — search, index, sitemap, help. These *support* navigation; they do
  not substitute for it.

**Wayfinding — four questions the interface must always answer**
1. Where am I? (current location indicated, persistently)
2. What's here? (scope and contents of the current place)
3. Where can I go? (visible, predictable exits)
4. How do I get back? (a reliable, conventional return path)

Add a fifth for anything with state: **where have I been?** (visited/read/completed
markers). Without it, users re-traverse and lose track in long lists.

**Rules**
- Structure navigation by the user's model of the domain, **never by backend entities**.
  Collection names, table names and service boundaries are not information architecture.
- Deep links must restore enough context to be comprehensible on arrival — arriving from
  a notification into a screen with no orientation is a dead end.
- Back must behave the way the platform's users expect. Custom back semantics are almost
  always a defect.

---

## 6. Information scent and foraging

**Information Foraging Theory** (Pirolli & Card): users behave like foragers, following
cues that predict where the information ("prey") lives, and abandoning a "patch" when
the expected yield drops below the cost of continuing.

**Information scent** is the strength of the predictive cue a label, link, or preview
gives about what lies behind it. It is the single strongest determinant of navigation
success — stronger than layout, stronger than aesthetics.

**Strong scent:** specific words matching the user's goal vocabulary; concrete nouns;
previews of the destination content; counts and metadata that indicate what's inside.
**Weak scent:** clever names, brand-invented terms, generic verbs ("Explore," "Discover,"
"Manage"), abstractions, single ambiguous icons.

**Symptoms of weak scent**
- **Pogosticking** — users bounce in and out of results/sections repeatedly. The cue
  did not predict the content.
- Immediate use of search on arrival at a navigation screen.
- Backtracking within a few seconds of entering a section.

**Trigger words** — the specific words a user is scanning for. If your label does not
contain the trigger word, the scent is weak no matter how elegant the taxonomy.

---

## 7. Search, browse, filter, sort — four different jobs

Merging these is one of the most common IA errors.

| Job | User state | Requirement |
|---|---|---|
| **Search** | Locate a known item or explore an evolving information need | Query tolerance, synonyms, typo tolerance, relevance and feedback suited to the goal |
| **Browse** | Does not know exactly; recognizes on sight | Strong scent, meaningful grouping, previews |
| **Filter** | Has a known set; wants a subset | Facets from real attributes; visible active filters; easy clearing |
| **Sort** | Has a set; wants a different order | Ordering only — must never remove items |

**Search design**
- **Known-item** search must tolerate typos, partial input, synonyms, and the user's
  vocabulary rather than the system's.
- **Zero results is a designed state**, not an error: say what was searched, why nothing
  matched, and offer a route forward (broaden, correct, browse, or create).
- Show what is being searched (scope), especially when scope is not the whole product.
- **Recall vs precision** — decide which the domain needs. Exploratory search should
  favor recall (show near-matches); an exact-item lookup should favor precision.

**Filtering**
- Active filters must be visible and individually removable.
- Never let filters silently produce an empty set with no explanation of which filter
  caused it.
- Zero-result filter states should indicate which constraint to relax.

---

## 8. Metadata and vocabularies

Metadata is what makes faceted browsing, filtering, sorting, search, and recommendation
possible. IA quality is bounded by metadata quality.

- **Controlled vocabulary** — the approved set of terms for a field. Prevents the
  synonym sprawl that destroys filtering.
- **Synonym ring** — maps equivalent user terms to one canonical term. The cheapest
  large improvement to any search.
- **Taxonomy** — hierarchical controlled vocabulary.
- **Ontology** — taxonomy plus typed relationships between entities. Needed when the
  product reasons about relationships rather than just storing them (this item *suits*
  that interest; this user *excluded* that category).

**Rule:** define the metadata model at design time, alongside the IA. Retrofitting
metadata onto content that already exists is expensive and usually incomplete —
and every downstream feature (filter, search, recommendation, assistant grounding)
inherits the gaps.

---

## 9. Findability, discoverability, accessibility

- **Findability** — can users locate something they know exists?
- **Discoverability** — will users encounter something they didn't know existed?
- **Accessibility** — can all users perceive and operate the structure? (Heading
  hierarchy, focus order, and landmark structure are IA concerns as much as visual ones.)

These require different solutions. Improving search does not improve discoverability.
Adding recommendations does not improve findability.

---

## 10. Validating IA

| Method | Answers | Cost |
|---|---|---|
| **Open card sort** | How do users naturally group and name this content? | Low |
| **Closed card sort** | Does our proposed structure match their model? | Low |
| **Hybrid card sort** | Both, with room for new categories | Low |
| **Tree testing** | Can users find things in the structure, without visual design? | Low, high value |
| **First-click testing** | Is the first navigation choice correct? (Strong predictor of overall task success) | Low |
| **Search log analysis** | What do users call things? What's missing? | Free, continuously available |

**Tree testing is the highest-value IA method** — it isolates structure and labeling
from visual design, so a pretty screen cannot mask a broken taxonomy.
**Search logs are the cheapest source of the users' actual vocabulary** — mine them
before inventing labels.

---

## 11. Anti-patterns

- **Backend-entity navigation** — the menu mirrors the data model.
- **Org-chart navigation** — the structure mirrors internal team boundaries.
- **Mixed schemes at one level** — see §2.
- **"Other" as a category** — see §4.
- **Search as an IA substitute** — shipping a search box instead of fixing the structure.
- **Mega-menu as avoidance** — exposing everything at once because prioritization was
  never done.
- **Depth for elegance** — a beautifully symmetrical five-level tree nobody can traverse.
- **Label invention** — brand-flavored names for standard concepts, killing scent for
  a naming win nobody asked for.
- **Filter/sort conflation** — a control labeled "sort" that removes items, or "filter"
  that reorders.

## Platform reference

[Apple tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
distinguishes top-level destinations, a dedicated Search tab, and overflow through More.
Apple recommends avoiding reliance on overflow; its existence does not make a taxonomy
sound or unsound by itself. Evaluate findability for the actual tasks and available space.

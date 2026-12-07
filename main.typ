#import "@preview/lambda-notes:0.1.0": *

#set text(font: "Roboto", size: 11pt)

#show: lambda-notes.with(
  title: align(center)[
    #set text(fill: rgb("#621360")) // The actual hex value of the UoP brand!
    // See: https://vectorlogo.es/wp-content/uploads/2020/01/university-of-portsmouth-style-guide.pdf
    #text(28pt, weight: "bold")[Programming Systems For Games]
    #v(-0.6em)
    #text(12pt, weight: "bold")[CT6PSGAM | M34772 | Level 6]
    #v(1em)
    #align(center)[
      #block(width: 50%)[
        #set text(size: 12pt, fill: black)

        #show table.cell.where(x: 0): set text(weight: "bold")
        #show table.cell.where(x: 1): set text(weight: "light")
        
        #table(
          columns: (1fr, 1fr),
          fill: none,
          stroke: none,
          inset: 4pt,
          align: (left, right),
          [Artefact Title], [TREMBLE],
          [Author], [Matt Ware],
          [Student ID], [UP2193347],
          [Word Count], [0],
        )
      ]
    ]
  ],
  color: black,
  show-outline: true,
  chapter-label: "section",
)

= Introduction

== The Artefact and Problem

TREMBLE is a basic multiplayer FPS, with a custom engine written in the Jai
programming language, integrating SDL3, OpenGL, Steamworks, and Box3D.

The artefact aims to address the core systems required to implement a
multiplayer FPS game: rendering, asset authoring and management, entity
management, and networking.

It utilises compile-time execution and code generation to implement integration
between the codebase and third-party tooling, and implement a custom network
replication system to achieve expressive, no-boilerplate code expected from
higher-level languages in a systems language.

== Context and Background Research

Every game has assets: the models, textures, levels, and shaders that make up
the game. These assets are often authored in external tools, and then imported.
This process can be slow; the "raw", interchange files are generally large, as
they contain much more information than is needed at runtime. @gregory_game_2018

Modern game engines such as Unreal Engine @epic_games_unreal_2024 implement
asset pipelines that convert raw assets into optimized formats for runtime use.
#cite(<llopis_delicious_2009>, form: "prose") advises that any computation that
can be done offline, such as parsing of raw formats, and transformations to
runtime data structures, should be done offline.

#cite(<gregory_game_2018>, form: "prose") also discusses the need for metadata
to describe how assets are imported, and recommends this data be represented in
a textual format, such that version control systems can generate diffs for
changes to the metadata.

#cite(<bilas_data-driven_2002>, form: "prose") discusses the need for
data-driven authoring workflows; assets like maps shouldn't require programming
knowledge to work on, so designing them shouldn't involve writing code. The
tooling for creating them should exist outside of the games codebase.

Modern engines like Source 2 provide tools such as Hammer
@valve_corporation_hammer_2015, which allow designers to author levels visually
using advanced mesh editing capabilities. While these tools are extremely
powerful, their complexity makes them difficult to implement, and specific
implementations like this are too closely tied to their engine to be reused.

With Quake, #cite(<id_software_quake_1996>, form: "prose") introduced the .map
file format for representing game levels, as well as the FGD file format, for
representing what entity types exist, and the data they have. The formats are
generalised enough that they saw continued use outside of Quake, and editors for
the formats are still in development today, such as Trenchbroom
@duske_trenchbroom_2026. Utilising this format would allow us to leverage
existing tooling.

One common implementation of an entity system is heavy polymorphism, where there
is a base entity class that all entities inherit from at some point
@gregory_game_2018. All entities in the world can then be stored in a single
array of Entity pointers, which allows for easy iteration and management.
However, it has poor cache locality, leading to high CPU cache misses, and leads
to heap fragmentation, as entities are not contiguously allocated in memory
@fabian_data-oriented_2018.

#cite(<nystrom_game_2014>, form: "prose") and #cite(<acton_data-oriented_2014>,
form: "prose") discuss an alternative approach; entity data is instead stored
in contiguous arrays, with entities being represented as indices into these
arrays. This maximises cache density, massively improving throughput during
iteration for entity updating and rendering.

(TODO: Rendering, we use OpenGL, but discuss how engines abstract rendering away
so entity code doesn't have to call OpenGL directly)

Multiplayer networking is a complex problem, and there are many approaches to
solving it. At the lowest level, the game interacts directly with network
sockets, and sends and receives raw packets @armitage_networking_2006. Nowadays,
most games use a higher-level networking library that is tied to the platform
that they are publishing to, such as Steamworks
@valve_corporation_steamworks_2026. The Steamworks SDK provides high-level
infrastructure for establishing P2P sessions between players (meaning there is
no need for a dedicated server), and sending messages between players.

Sending messages is only part of the problem; the game must also determine what
data to send, and when. Some engines may require the developer to write bespoke
networking code for each entity, to define exactly what needs to be sent, and
how to handle incoming messages. This hurts iteration speed, and is prone to
bugs. Unreal Engine @epic_games_unreal_2024 implements a more sophisticated
system; the engine introspects the objects in the world, and automatically
generates code to replicate their state over the network.

While C++ is standard for game development, it lacks features that game
developers benefit from, especially in respect to introspection at compile time
and runtime. Unreal Engine implements Unreal Header Tool
@epic_games_unreal_nodate to address this, which parses C++ header files to
generate introspection data for the defined types. Jai @thekla_inc_jai_2025 is a
closed beta programming language designed for game development; while it is
comparable to C, it has extremely powerful metaprogramming abilities. Types can
be introspected at both compile time and runtime, and code can be generated at
compile time. With these features, we can implement a system similar to Unreal
Header Tool, without having to implement a custom parser, which is a complex and
error-prone task.

= Analysis

== Requirements

== Rationale

== Implementation

= Reflection

== Behaviour and Results

== Problems, Limitations, and Edge Cases

== Alternatives, Improvements, and Future Directions

== Personal Performance

= Conclusion

= Bibliography

// Disable title on the bibliography as it does not correctly increment the chapter counter.
#bibliography("refs.bib", full: true, style: "apa", title: none)

= Old Template

== Introduction

These are example notes generated from the *lambda-notes* template. They show off
headings, notes, callouts, tables, code, algorithms, and cross-references.

Jump ahead to the @sorting section, or check out an external link like
#link("https://typst.app")[the Typst website].

#note[
  This is a plain *note* block — use it for asides that don't need a color.
]

#callout(title: "Tip", color: green)[
  Use `callout` with a `color` and an optional `title` to highlight tips,
  warnings, or definitions.
]

#callout(title: "Definition", color: orange)[
  A *graph* is a pair $(V, E)$ of vertices and edges.
]

=== Comparing approaches

#table(
  columns: 3,
  [*Approach*], [*Time*], [*Space*],
  [Brute force], [$O(n^2)$], [$O(1)$],
  [Divide & conquer], [$O(n log n)$], [$O(n)$],
  [Dynamic programming], [$O(n)$], [$O(n)$],
)

```python
def fibonacci(n: int) -> int:
    a, b = 0, 1
    for _ in range(n):
        a, b = b, a + b
    return a
```

== Sorting algorithms <sorting>

=== Heapsort

#algorithm-figure(
  "Heapsort",
  {
    Procedure(
      "HEAPSORT",
      ("A", "n"),
      {
        Call("BUILD-MAX-HEAP", [A, n])
        For($i=n "DOWNTO" 2$, {
          Comment[Exchange $A[1]$ with $A[i]$]
          Assign[A.heap-size][A.heap.size-1]
          Call("MAX-HEAPIFY", [A, 1])
        })
      },
    )
  },
)

Heapsort runs in $O(n log n)$ time on a sorted array of size $n$.

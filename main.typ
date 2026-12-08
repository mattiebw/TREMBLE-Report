#import "@preview/lambda-notes:0.1.0": *
#import "@preview/wordometer:0.1.6": word-count, total-words

// Enable word count tracking, and exclude code blocks from the count.
#show: word-count.with(exclude: raw.where(block: true))

// Use a nice font!
#set text(font: "Roboto", size: 11pt)

// Add Jai syntax highlighting support
#show raw.where(lang: "jai"): set raw(
  syntaxes: "Jai.sublime-syntax"
)

// Title page and global theming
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
          [Word Count], [#total-words],
        )
      ]
    ]
  ],
  color: black,
  show-outline: true,
  chapter-label: "section",
)

= Introduction

== Artefact and Problem

TREMBLE is a basic multiplayer FPS, with a custom engine written in the Jai
programming language.

Previous projects I have developed have had poor loading and runtime
performance. To address this, TREMBLE implements a custom compile-time asset
pipeline, and a cache-efficient entity system. Games written from scratch in
systems languages can have poor developer experience due to significant
boilerplate requirements. To address this, TREMBLE implements a
host-authoritative networking system with reflection-driven automatic
replication, and supports third-party level editing tools.

The artefact also contains rendering and physics functionality, but this report
won't cover those systems.

== Context and Background Research

Importing the "raw" interchange data for game assets is often time and space
intensive, as they contain much more information than is needed at runtime
@gregory_game_2018. #cite(<llopis_delicious_2009>, form: "prose") advises that
any computation that can be done offline, such as cooking of raw formats into
runtime optimised data, should be done offline. #cite(<bilas_data-driven_2002>,
form: "prose") argues for data-driven authoring workflows; assets like maps
shouldn't involve writing code. The tooling for creating them should exist
outside of the game's codebase.

With Quake, #cite(<id_software_quake_1996>, form: "prose") introduced the .map
file format for representing game levels @yang_map_2024, as well as the
FGD file format @yang_fgd_nodate, for representing what entity types
exist, and the data they have. The formats are generalised enough that they saw
continued use, including support for modern game engines like Godot
@crawford_funcgodot_2026 and editors such as TrenchBroom
@duske_trenchbroom_2026.

One common implementation of an entity system is an array of heap-allocated
polymorphic objects @gregory_game_2018. However, this approach has poor cache
locality, leading to high CPU cache misses, and leads to heap fragmentation, as
entities are not contiguously allocated in memory @fabian_data-oriented_2018.

#cite(<nystrom_game_2014>, form: "prose") and #cite(<acton_data-oriented_2014>,
form: "prose") discuss an alternative approach; entity data is instead stored in
contiguous arrays, with entities being represented as indices into these arrays.
This maximises cache density, massively improving throughput during iteration
for entity updating and rendering; #cite(<sahan_comparative_2026>, form:
"prose") show a 37x speedup in Godot.

Multiplayer networking is a complex problem; at the lowest level, the game
interacts directly with network sockets, and sends and receives raw packets
@armitage_networking_2006. A simpler option is to use a higher-level networking
library, such as Steamworks @valve_corporation_steam_nodate, which provides
infrastructure for establishing P2P sessions between players, and sending
messages between players.

Sending messages is only part of the problem; the game must also determine what
data to send, and to who. Some engines may require the developer to write
bespoke networking code for each entity, to define exactly what needs to be
sent, and how to handle incoming messages. Unreal Engine implements a more
sophisticated system; the engine introspects the objects in the world, and
automatically generates code to replicate their state over the network
@epic_games_networking_2026.

/*
While C++ is standard for game development, it only recently gained support for
introspection at compile-time @childers_reflection_2025. Unreal Engine
implements Unreal Header Tool @epic_games_unreal_2026 to address this, which
parses C++ header files to generate introspection data for the defined types.
Jai @thekla_inc_jai_2025 is a programming language designed for game
development, with powerful metaprogramming abilities @balbaert_way_2026.
*/

Overall, the research indicates that underlying data representation has a
significant impact on performance (as it affects memory access patterns) and
developer experience (as it affects the ease of development and maintenance),
and that compile-time reflection can be used to improve both of these aspects.

= Analysis

== Requirements

Adding a new asset should be as simple as adding a new source file to the
Content folder. The system should then cook the assets to a runtime format only
if they have changed, improving compile-times, and the game should load them
quickly at runtime, aiming for less than 100ms for all assets to be loaded.

The entity system must be cache efficient, and allow for easy iteration over all
entities, addressing poor runtime performance. Adding new entity types should be
simple and free of boilerplate, and the entity declaration should be a single
source of truth across the game's internals, the network, and the level editor,
addressing the poor developer experience from significant boilerplate.

The multiplayer functionality should not require complex setup like a dedicated
server or port forwarding. The replication of entities across clients should be
automatic, but configurable for each property of an entity. Motion of entities
should have no visible stutter at 20hz network updates.

== Rationale

compile-time cooking to binary formats allows for the optimisation of data for
runtime use, meaning the game loads quicker, as it can skip expensive parsing at
runtime; most of the loading at runtime is therefore reduced to simple memory
copies. For example, it transforms mesh files from any given model format into
vertex and index buffers using Assimp @gessler_open_2026 that can be directly
uploaded to the GPU, and shaders are compiled to Spir-V bytecode instead of GLSL
source, skipping GLSL compilation, which is expensive, and can differ between
GPU drivers @kessenich_introduction_2015.

Entities are stored in bucket arrays - arrays of contiguous memory that are
allocated in fixed-size buckets, giving them pointer stability and much better
cache locality than traditional OOP methods @nystrom_game_2014. Entities are
stored as "megastructs", meaning each entity type has all its data stored in a
single struct, rather than being split across multiple components.

Steam networking was chosen for its ease of use, both on the implementation
side, and for the end user. In comparison to working with raw sockets, the
per-platform implementation details are abstracted away, as are optimisations
such as Nagle's algorithm, which merges small packets together to reduce network
congestion @armitage_networking_2006. For the end user, it allows them to
connect to other players without needing to set up a dedicated server, or
configure port forwarding on their router.

The replication system only sends properties that have changed, to save network
bandwidth, improving network stability. It uses the hash of each property's
value to determine if it needs replicating, as opposed to a dirty flag, as it
detects indirect changes. However, it is more expensive to compute. Messages
related to adding and removing entities are sent reliably, meaning they will
always arrive, and in order. Messages related to updating entity properties are
sent unreliably, meaning they may be dropped, and may arrive out of order. This
is acceptable as replication packets are frequent. Interpolation targets the
value 150ms in the past, slightly higher than recommended by
#cite(<bernier_latency_2001>, form: "prose"), as a compromise between latency
and smoothness.

Jai @thekla_inc_jai_2026 was chosen for implementation due to its powerful
metaprogramming functionality, suitability for data-oriented programming, and a
genuine interest in trying out the language. While C++ does have introspection
features as of C++26, they are not as extensive as Jai's, as there is no way to
add code at compile-time. Additionally, it is not yet implemented by MSVC
@cppreferencecom_contributors_c26_2026. With C++, I would either have had to
implement a complex custom parser like UHT, or resorted to a more manual
approach like macros or a separate entity definition format, which would not
have met my requirements for developer experience. Languages like C\# have
reflection, but it is harder to match the performance of a systems language.

== Implementation

Raw map files generated by tools like TrenchBroom @duske_trenchbroom_2026
represent level geometry as a set of brushes, which are convex polyhedra defined
by a set of planes, defined by three non-collinear points.
#cite(<hajnoczi_map_2001>, form: "prose") describes how to convert these brushes
into a set of regular polygonal meshes, which can be consumed by the GPU for
rendering. I extend that implementation to split the meshes by material,
allowing us to batch draw calls by face texture. Original brush meshes are also
stored, so Box3D can generate convex hull colliders for them. This demonstrates
the benefits of pre-computation, as this is an expensive but one-off process.

Compile-time AST inspection is used to discover all entity and packet types; it
loops over all struct definitions and looks for those with the `\@Entity` and
`\@Packet` tags. The `\#insert` directive - which adds string literals to the
program as code - is used to add generated code for the entity and replication
systems, including entity storage, and network-stable identifiers. The same
reflected data is used to generate the entity definition file for the level
editor using string templates and basic replace procedures.

The main game loop runs as fast as possible, and updates subsystems like input,
entities, and rendering. Separately, physics steps runs at a fixed 60hz based on
#cite(<fiedler_fix_2004>, form: "prose"), and replication runs at a fixed 20hz.
Network messages are polled every frame; when one is received, the packet ID is
decoded with generated code, and routed to the appropriate handler, which must
be defined or else a compile-time error is generated. If an interpolated
property is updated, the new value and its timestamp are added to a small ring
buffer of past values, which is queried every frame to determine the
interpolated value to use for rendering. See Figure 1 for more.

#figure(image("TrembleDataFlow.drawio.png", width: 100%), caption:
[A data flow diagram for the replication system])

Assets can reference other assets, but the order of loading is random, so the
system must handle this. I do this by loading all assets in two passes; the
first pass loads all assets, and the second pass resolves any references.

= Reflection

== Behaviour and Results

Asset loading time at runtime is very fast compared to the time it takes to
process the raw asset data. For example, loading the main map takes 1ms,
compared to about a second to process the raw .map file - a speedup of 1000x.
It's important to note that the runtime load time is an optimised machine code
binary, while the cooking is run as bytecode. Regardless, the speedup is
significant, and the runtime load time is well within the requirements. Texture
loading is the current bottleneck, as the texture assets remain in PNG format.
Overall, the entire set of assets takes about 1.5 seconds to cook, and 50ms to
load at runtime.

Entities of the same type are stored contiguously in memory, improving cache
locality. Iteration is simple, thanks to code generation. Hosting or joining a
multiplayer session is a one-button process, thanks to Steam integration. The
reflection system replicates the world state to clients correctly, and
interpolated properties are correctly smoothed out to avoid any stutter when the
connection is stable - this is visible in the accompanying video.

To test the developer experience, I implemented a new entity type: a simple
jump pad. Adding the visual assets was straightforward, and involved simply
copying the source files into the Content folder. Defining the entity and its
properties was simply creating a struct in the source code, and its properties
were correctly exposed to the level editor, and replicated to clients. Overall,
I believe the goal was met; adding a new entity type with reflection support was
simple, and required no boilerplate code:

```jai
JumpPadEntity :: struct @Entity
{
    using #as primEntity: PrimitiveEntity;

    model:     Asset_Ref(ModelAsset);          @Replicated
    materials: [..]Asset_Ref(MaterialAsset);   @Replicated
    force:     float32 = 25;                   @Replicated
}
```

== Problems, Limitations, and Edge Cases

Asset cooking works well, but there is significant upfront work per asset type
to implement the custom binary format, and this means the source data is not
available at runtime, which can make debugging more difficult.

Depending on Steam for networking made testing difficult, as each client
requires an instance of Steam with a different account logged in, so two clients
running on the same machine cannot connect to each other. I was able to mitigate
this by running a second instance in a virtual machine, but this limited
performance, as the VM didn't have access to the GPU.

When testing replication on a VM, I found that the systems differed in their
timekeeping, which caused interpolation timestamps to be multiple days off. This
was mitigated by constantly calculating the time offset between the two systems
by requesting the host's time value, and calculating the difference, while
considering the network latency. This offset is then applied to the client's time
value when sending replication messages, synchronising the time across the
network.

Some moving entities stutter when the connection is unstable, or during the
period after their creation where no interpolation data is available. The cause
of this is that entities rely entirely on the host for their transform data.
Client-side prediction of motion @bernier_latency_2001 could be implemented to
solve this; it would be interesting to explore implementing this in a way that
maintains the low-boilerplate requirement - prediction could be another flag that could be set on a per-entity basis.

If an unreliable replication packet is dropped, and the value does not
subsequently change for the host, then the client will never receive the update.
Possible solutions for this include sending a full state update every so often,
or implementing a lightweight reliable messaging system for replication packets,
which is what Unreal Engine does @epic_games_networking_2026.

If an asset references another, it is not rebuilt when the referenced asset is,
as the system only cares if the source file has changed. A more robust solution
would track dependencies as well, and take them into account.

== Alternatives, Improvements, and Future Directions

Asset loading could be easily multithreaded, as the assets are independent of each other.

Instead of relying solely on Steam for sessions, the networking backend should
be abstracted, allowing for other backends such as a custom TCP/UDP
implementation (which could allow for easier local testing using a loopback
connection), or other platforms like Epic Online Services @epic_games_epic_2026.
I could continue to utilise Steam's networking backend, as it is available
separate to the Steamworks SDK as an open source library
@valve_corporation_gamenetworkingsockets_2026.

The replication system allows some properties to be OwnerAuth, which means the
client that owns the entity is allowed to set the value of the property, and the
host will accept it. It is through this mechanism that clients are able to move
their player character. However, this is a security risk, as a malicious client
could set their position to be anywhere. An initial level of anticheat could be
implemented by having the host validate the position; it could check the
difference and validate that the movement is reasonably possible with the
player's speed, and that it would not involve impossible physics
@bethea_server-side_2008. If not, the host could reject the packet, or kick the
player.

The entity system does not implement a true ECS. Even in this small project,
while the entity system has simpler implementation than an ECS, the problems of
inheritance versus composition are apparent; some entities have to reimplement
functionality that could have been shared, or inherit data that is not used. A
true ECS would allow for more flexibility, and would allow for more complex
entity types to be created without boilerplate. Furthermore, the current entity
system still uses function pointers for entity behaviour, which is not ideal for
cache locality. Even in this form, the functions could be resolved to static
calls using compile-time code generation. A full entity component system would
improve cache locality further, by spending more of the cache line on data that
is being used by the current system @nystrom_game_2014.

Quake maps are simple to implement, and have mature tooling. However, they are
not as flexible as modern formats that use regular polygonal meshes to represent
level geometry. Quake map brushes cannot be concave, for example. Furthermore,
while computers of the era did not have the processing power to manipulate
complex meshes in real time, modern computers do; there is no need to save
brushes as a set of planes, as shown by Hammer 2 @valve_corporation_hammer_2015.

== Personal Performance

The artefact did largely meet the requirements I set, and I gained understanding
of the uses of metaprogramming, which is a powerful tool that is emphasised in
most modern languages.

The learning curve of using a new language meant I made architectural decisions
that led to technical debt that I did not have time to address; multiple
reflection and serialisation systems exist, and global state is used, with some
code using up to 5 levels of indirection. With this in mind, I would also spend
a more time planning the architecture of the artefact in the future.

The decision to use Jai as the implementation language allowed me to experiment
with a new language, and understand the uses of metaprogramming. However, it
slowed down development significantly, as the language does not have a mature
ecosystem (I had to write bindings for Box3D myself), lacks a comprehensive
standard library, and has limited documentation.

= Conclusion

TREMBLE demonstrates that metaprogramming, compile-time reflection, offline
processing, and data-oriented design can be used to implement a performant game
in respect to load and runtime, but with minimal repetitive code. Testing
demonstrated that the artefact largely met the requirements initially set out,
and that the artefact is a good starting point for future development to address
limitations such as unreliable replication, client-side authority and
prediction, and a more flexible entity system. Overall, I have gained valuable
practical experience in designing, implementing, and evaluating game systems.

= References

// Disable title on the bibliography as it does not correctly increment the chapter counter.
// Also, remove the trailing comma from citations - this is a known bug, apparently!
#{
  show regex("\(\d{4}[a-z]?,\s*\)"): it => {
    it.text.replace(regex(",\s*\)"), ")")
  }
  bibliography("refs.bib", full: false, style: "apa", title: none)
}

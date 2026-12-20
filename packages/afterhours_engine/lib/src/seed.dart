/// Seeded campus world for the demo: one student who wants to go to a music
/// festival alone, the events around them, and the people who are also
/// going solo. Deterministic so the demo plays the same way every time.
library;

import 'graph.dart';
import 'models.dart';
import 'progression.dart';
import 'world.dart';

abstract final class Seed {
  static const meId = 'me';
  static const festivalId = 'neon_nights';
  static const followUpId = 'afterglow_rooftop';

  static const interests = <Interest>[
    Interest('indie', 'Indie music', InterestCategory.music),
    Interest('edm', 'Electronic', InterestCategory.music),
    Interest('hiphop', 'Hip-hop', InterestCategory.music),
    Interest('livegigs', 'Live gigs', InterestCategory.music),
    Interest('guitar', 'Guitar', InterestCategory.music),
    Interest('valorant', 'Valorant', InterestCategory.gaming),
    Interest('boardgames', 'Board games', InterestCategory.gaming),
    Interest('retro', 'Retro games', InterestCategory.gaming),
    Interest('ai', 'AI & ML', InterestCategory.tech),
    Interest('webdev', 'Web dev', InterestCategory.tech),
    Interest('robotics', 'Robotics', InterestCategory.tech),
    Interest('cricket', 'Cricket', InterestCategory.sport),
    Interest('football', 'Football', InterestCategory.sport),
    Interest('bouldering', 'Bouldering', InterestCategory.sport),
    Interest('photo', 'Photography', InterestCategory.arts),
    Interest('sketch', 'Sketching', InterestCategory.arts),
    Interest('film', 'Film', InterestCategory.arts),
    Interest('poetry', 'Poetry', InterestCategory.culture),
    Interest('standup', 'Stand-up', InterestCategory.culture),
    Interest('anime', 'Anime', InterestCategory.culture),
    Interest('streetfood', 'Street food', InterestCategory.food),
    Interest('coffee', 'Coffee', InterestCategory.food),
    Interest('trekking', 'Trekking', InterestCategory.outdoors),
    Interest('stargazing', 'Stargazing', InterestCategory.outdoors),
  ];

  static const _all = {Slot.friEve, Slot.satDay, Slot.satEve, Slot.sunDay, Slot.weekdayEve};

  static const me = Student(
    id: meId,
    name: 'Maya Rao',
    course: 'B.Des Communication',
    year: 2,
    interests: {'indie', 'livegigs', 'photo', 'coffee', 'film', 'edm'},
    energy: SocialEnergy.meetNew,
    availability: {Slot.friEve, Slot.satEve, Slot.sunDay},
    zone: 2,
    budget: 2000,
  );

  static const students = <Student>[
    // Solo festival-goers who match Maya well.
    Student(
        id: 'kabir',
        name: 'Kabir Mehta',
        course: 'B.Tech CSE',
        year: 2,
        interests: {'indie', 'livegigs', 'guitar', 'coffee', 'webdev'},
        energy: SocialEnergy.meetNew,
        availability: {Slot.friEve, Slot.satEve, Slot.weekdayEve},
        zone: 2,
        reputation: 0.82),
    Student(
        id: 'zoya',
        name: 'Zoya Khan',
        course: 'BA Mass Media',
        year: 3,
        interests: {'photo', 'film', 'indie', 'edm', 'anime'},
        energy: SocialEnergy.creative,
        availability: {Slot.satEve, Slot.sunDay, Slot.satDay},
        zone: 3,
        reputation: 0.9),
    Student(
        id: 'arjun',
        name: 'Arjun Iyer',
        course: 'B.Sc Physics',
        year: 1,
        interests: {'edm', 'livegigs', 'stargazing', 'coffee'},
        energy: SocialEnergy.highlySocial,
        availability: {Slot.friEve, Slot.satEve},
        zone: 1,
        reputation: 0.7),
    Student(
        id: 'tara',
        name: 'Tara Dsouza',
        course: 'B.Des Fashion',
        year: 2,
        interests: {'indie', 'sketch', 'photo', 'livegigs', 'streetfood'},
        energy: SocialEnergy.meetNew,
        availability: {Slot.satEve, Slot.sunDay},
        zone: 2,
        reputation: 0.78),
    // Solo but weaker fits.
    Student(
        id: 'dev',
        name: 'Dev Malhotra',
        course: 'BBA',
        year: 3,
        interests: {'cricket', 'hiphop', 'valorant'},
        energy: SocialEnergy.competitive,
        availability: {Slot.satEve, Slot.weekdayEve},
        zone: 4,
        reputation: 0.55),
    Student(
        id: 'nisha',
        name: 'Nisha Pillai',
        course: 'MBBS',
        year: 2,
        interests: {'hiphop', 'edm', 'football'},
        energy: SocialEnergy.highlySocial,
        availability: {Slot.satEve},
        zone: 0,
        reputation: 0.6),
    Student(
        id: 'sam',
        name: 'Sam Thomas',
        course: 'B.Tech ECE',
        year: 4,
        interests: {'robotics', 'retro', 'boardgames'},
        energy: SocialEnergy.chill,
        availability: {Slot.sunDay, Slot.weekdayEve},
        zone: 4,
        reputation: 0.65),
    // Going with friends already.
    Student(
        id: 'riya',
        name: 'Riya Sen',
        course: 'B.Des Communication',
        year: 2,
        interests: {'indie', 'photo', 'poetry', 'coffee'},
        energy: SocialEnergy.creative,
        availability: {Slot.friEve, Slot.satEve, Slot.sunDay},
        zone: 2,
        reputation: 0.88),
    Student(
        id: 'ishaan',
        name: 'Ishaan Gupta',
        course: 'B.Tech CSE',
        year: 3,
        interests: {'ai', 'webdev', 'valorant', 'anime'},
        energy: SocialEnergy.competitive,
        availability: {Slot.friEve, Slot.weekdayEve, Slot.satDay},
        zone: 1,
        reputation: 0.74),
    Student(
        id: 'meera',
        name: 'Meera Joshi',
        course: 'BA English',
        year: 1,
        interests: {'poetry', 'standup', 'film', 'coffee'},
        energy: SocialEnergy.chill,
        availability: {Slot.friEve, Slot.sunDay},
        zone: 3,
        reputation: 0.8),
    Student(
        id: 'rohan',
        name: 'Rohan Das',
        course: 'B.Arch',
        year: 4,
        interests: {'sketch', 'trekking', 'bouldering', 'photo'},
        energy: SocialEnergy.creative,
        availability: {Slot.satDay, Slot.sunDay},
        zone: 3,
        reputation: 0.76),
    Student(
        id: 'ananya',
        name: 'Ananya Bose',
        course: 'B.Sc CS',
        year: 2,
        interests: {'ai', 'robotics', 'boardgames', 'coffee'},
        energy: SocialEnergy.meetNew,
        availability: _all,
        zone: 1,
        reputation: 0.84),
  ];

  static DateTime _d(int day, int hour) => DateTime(2027, 1, day, hour);

  static final events = <Event>[
    Event(
      id: festivalId,
      title: 'Neon Nights Fest',
      category: EventCategory.music,
      tags: {'indie', 'edm', 'livegigs', 'photo'},
      venue: 'North Lawns',
      slot: Slot.satEve,
      startsAt: _d(9, 17),
      price: 499,
      description:
          'The campus music festival. Three stages of live indie and electronic sets, a silent disco tent, a mural wall and a crowd that stays till the headliner.',
      activities: const [
        Activity('Main Stage live sets', 'Main Stage'),
        Activity('Silent disco', 'Disco Tent'),
        Activity('Paint the mural wall', 'Mural Wall'),
        Activity('Dance-off', 'Main Stage'),
        Activity('Food trucks', 'Lantern Gate'),
      ],
      capacity: 1200,
      followUpId: followUpId,
    ),
    Event(
      id: 'hack_night',
      title: 'Hack Night 48',
      category: EventCategory.tech,
      tags: {'ai', 'webdev', 'robotics'},
      venue: 'Innovation Lab',
      slot: Slot.friEve,
      startsAt: _d(8, 19),
      price: 0,
      description: 'An overnight build-a-thing hackathon. Form a team, build, demo at sunrise. Prizes for the weirdest idea.',
      activities: const [Activity('Team formation', 'Atrium'), Activity('Demo stage', 'Lab 2')],
    ),
    Event(
      id: 'open_mic',
      title: 'Open Mic: Unplugged',
      category: EventCategory.culture,
      tags: {'poetry', 'standup', 'guitar', 'indie'},
      venue: 'Amphitheatre Café',
      slot: Slot.friEve,
      startsAt: _d(8, 20),
      price: 0,
      description: 'Acoustic sets, poetry and five-minute stand-up. Slow, cosy, chai on tap.',
    ),
    Event(
      id: 'film_club',
      title: 'Midnight Film Club',
      category: EventCategory.arts,
      tags: {'film', 'anime', 'photo'},
      venue: 'Seminar Hall B',
      slot: Slot.sunDay,
      startsAt: _d(10, 16),
      price: 99,
      description: 'A double bill of cult classics, then a relaxed discussion over coffee.',
    ),
    Event(
      id: 'food_crawl',
      title: 'Street Food Crawl',
      category: EventCategory.food,
      tags: {'streetfood', 'coffee', 'photo'},
      venue: 'Meet at Main Gate',
      slot: Slot.sunDay,
      startsAt: _d(10, 11),
      price: 300,
      description: 'Six stalls, one map, small groups. Meet people, eat everything, vote for the best chaat.',
    ),
    Event(
      id: 'valorant_lan',
      title: 'Valorant LAN Clash',
      category: EventCategory.gaming,
      tags: {'valorant', 'retro'},
      venue: 'Esports Room',
      slot: Slot.satDay,
      startsAt: _d(9, 12),
      price: 150,
      description: 'A 5v5 tournament with a prize pool. Bring a team or get matched into one.',
    ),
    Event(
      id: 'sunrise_trek',
      title: 'Sunrise Trek',
      category: EventCategory.outdoors,
      tags: {'trekking', 'stargazing', 'photo'},
      venue: 'Bus from Gate 3',
      slot: Slot.sunDay,
      startsAt: _d(10, 4),
      price: 650,
      description: 'Stargazing on the climb and sunrise at the top. Relaxed pace.',
    ),
    Event(
      id: 'st_hackathon',
      title: 'st. Hackathon: 12-Hr Sprint',
      category: EventCategory.tech,
      tags: {'ai', 'webdev', 'robotics'},
      venue: 'Student Tribe HQ · Madhapur',
      slot: Slot.satDay,
      startsAt: _d(11, 9),
      price: 0,
      description:
          'Flagship 12-hour student sprint. Team up with builders & designers, ship a working prototype, and pitch to industry mentors.',
      activities: const [
        Activity('Team Mixer', 'Main Atrium'),
        Activity('Mentor Office Hours', 'Pod B'),
        Activity('Final Demo Stage', 'Auditorium'),
      ],
      capacity: 300,
    ),
    Event(
      id: 'ai_workshop',
      title: 'GenAI & UI/UX Workshop',
      category: EventCategory.tech,
      tags: {'ai', 'webdev', 'sketch'},
      venue: 'Design Studio 204',
      slot: Slot.weekdayEve,
      startsAt: _d(12, 17),
      price: 99,
      description:
          'Hands-on 3-hour workshop: go from wireframe to live AI-powered app with mentors. Laptops + curiosity required.',
      activities: const [
        Activity('Figma Sprint', 'Studio A'),
        Activity('Live Code Lab', 'Studio B'),
      ],
      capacity: 120,
    ),
    Event(
      id: 'startup_pitch',
      title: 'Campus Founders Pitch Night',
      category: EventCategory.culture,
      tags: {'ai', 'webdev', 'coffee'},
      venue: 'Auditorium Hall A',
      slot: Slot.friEve,
      startsAt: _d(13, 18),
      price: 0,
      description:
          '3-minute student startup pitches, co-founder speed matching, and chai networking with early-stage founders.',
      activities: const [
        Activity('3-Min Pitches', 'Main Stage'),
        Activity('Co-Founder Mixer', 'Chai Counter'),
      ],
      capacity: 250,
    ),
    Event(
      id: 'resume_mixer',
      title: 'Internships & Mentorship Mixer',
      category: EventCategory.culture,
      tags: {'webdev', 'ai', 'coffee'},
      venue: 'Placement Cell Lawn',
      slot: Slot.sunDay,
      startsAt: _d(14, 15),
      price: 0,
      description:
          '1:1 resume reviews, mock interviews, and verified campus gig & internship leads with working alumni.',
      activities: const [
        Activity('Resume Roast Booths', 'North Tent'),
        Activity('1:1 Mentor Tables', 'South Lawn'),
      ],
      capacity: 200,
    ),
    Event(
      id: 'design_jam',
      title: 'Figma & Pixel Art Design Jam',
      category: EventCategory.arts,
      tags: {'sketch', 'photo', 'anime'},
      venue: 'Media Lab 1',
      slot: Slot.satDay,
      startsAt: _d(14, 11),
      price: 49,
      description:
          '4-hour creative jam for illustrators, UI designers & front-end devs. Get paired into mini-squads and ship a mini-world.',
      activities: const [
        Activity('Prompt Reveal', 'Lab 1'),
        Activity('Showcase Gallery', 'Lobby'),
      ],
      capacity: 100,
    ),
    Event(
      id: 'robotics_expo',
      title: 'RoboWars & Maker Expo',
      category: EventCategory.tech,
      tags: {'robotics', 'ai', 'retro'},
      venue: 'Central Quad',
      slot: Slot.satEve,
      startsAt: _d(16, 16),
      price: 120,
      description:
          'Autonomous bot battles, student drone demos, and hands-on hardware soldering & Arduino tables.',
      activities: const [
        Activity('Bot Arena', 'Quad Center'),
        Activity('Maker Stalls', 'East Wing'),
      ],
      capacity: 500,
    ),
    Event(
      id: followUpId,
      title: 'Afterglow Rooftop Session',
      category: EventCategory.music,
      tags: {'indie', 'guitar', 'livegigs'},
      venue: 'Library Rooftop',
      slot: Slot.friEve,
      startsAt: _d(15, 19),
      price: 0,
      description: 'Unlocked for squads who finished the Neon Nights quest. An acoustic sunset set for 40 people.',
      capacity: 40,
    ),
  ];

  static const attendance = <Attendance>[
    Attendance('kabir', festivalId, solo: true, lookingForCompany: true),
    Attendance('zoya', festivalId, solo: true, lookingForCompany: true),
    Attendance('arjun', festivalId, solo: true, lookingForCompany: true),
    Attendance('tara', festivalId, solo: true, lookingForCompany: true),
    Attendance('dev', festivalId, solo: true, lookingForCompany: true),
    Attendance('nisha', festivalId, solo: true, lookingForCompany: true),
    Attendance('sam', festivalId, solo: true, lookingForCompany: true),
    Attendance('riya', festivalId),
    Attendance('meera', festivalId),
    Attendance('ishaan', 'hack_night'),
    Attendance('ananya', 'hack_night', solo: true, lookingForCompany: true),
    Attendance('sam', 'hack_night', solo: true, lookingForCompany: true),
    Attendance('meera', 'open_mic'),
    Attendance('riya', 'open_mic'),
    Attendance('kabir', 'open_mic', solo: true, lookingForCompany: true),
    Attendance('zoya', 'film_club', solo: true, lookingForCompany: true),
    Attendance('meera', 'film_club'),
    Attendance('tara', 'food_crawl', solo: true, lookingForCompany: true),
    Attendance('ananya', 'food_crawl'),
    Attendance('dev', 'valorant_lan'),
    Attendance('ishaan', 'valorant_lan'),
    Attendance('rohan', 'sunrise_trek'),
    Attendance('ishaan', 'st_hackathon', solo: true, lookingForCompany: true),
    Attendance('ananya', 'st_hackathon', solo: true, lookingForCompany: true),
    Attendance('kabir', 'st_hackathon', solo: true, lookingForCompany: true),
    Attendance('riya', 'ai_workshop', solo: true, lookingForCompany: true),
    Attendance('ananya', 'ai_workshop', solo: true, lookingForCompany: true),
    Attendance('zoya', 'startup_pitch', solo: true, lookingForCompany: true),
    Attendance('dev', 'startup_pitch', solo: true, lookingForCompany: true),
    Attendance('meera', 'resume_mixer', solo: true, lookingForCompany: true),
    Attendance('sam', 'resume_mixer', solo: true, lookingForCompany: true),
    Attendance('tara', 'design_jam', solo: true, lookingForCompany: true),
    Attendance('rohan', 'design_jam', solo: true, lookingForCompany: true),
    Attendance('sam', 'robotics_expo', solo: true, lookingForCompany: true),
    Attendance('arjun', 'robotics_expo', solo: true, lookingForCompany: true),
  ];

  /// Past event that already ties Maya to a couple of people.
  static const orientation = GraphNode('orientation', NodeKind.event, 'Orientation Mixer');

  static const festivalQuest = Quest(
    id: 'neon_frequencies',
    eventId: festivalId,
    title: 'Festival Frequencies',
    blurb: 'Five stops across Neon Nights. Every one needs the squad, and two need someone new.',
    xp: 120,
    achievementId: 'quest_crew',
    collectible: 'Neon Nights holo ticket',
    steps: [
      QuestStep(
          id: 'gather',
          title: 'Gather at Lantern Gate',
          hint: 'Everyone checks in at the meetup point.',
          kind: QuestStepKind.meetup,
          area: 'Lantern Gate'),
      QuestStep(
          id: 'disco',
          title: 'Silent disco duet',
          hint: 'Pick the same channel as a squadmate you met today.',
          kind: QuestStepKind.withSomeoneNew,
          area: 'Disco Tent'),
      QuestStep(
          id: 'quiz',
          title: 'Stage trivia',
          hint: 'Answer together. Anyone can lock it in.',
          kind: QuestStepKind.quiz,
          area: 'Main Stage',
          question: 'Which stage closes the night at Neon Nights?',
          options: ['Disco Tent', 'Main Stage', 'Mural Wall'],
          answer: 1),
      QuestStep(
          id: 'mural',
          title: 'Squad portrait at the Mural Wall',
          hint: 'Add your squad\'s mark to the wall and snap it.',
          kind: QuestStepKind.photo,
          area: 'Mural Wall'),
      QuestStep(
          id: 'recruit',
          title: 'Bring one more to the dance-off',
          hint: 'Invite a solo attendee outside your squad to join you.',
          kind: QuestStepKind.recruit,
          area: 'Main Stage'),
    ],
  );

  /// Past ties and non-event nodes. History: Maya met Riya at orientation
  /// and stayed connected; Riya has quested with Zoya and Meera. Kabir was
  /// also at orientation.
  static const extraNodes = <GraphNode>[
    orientation,
    GraphNode('c_photo', NodeKind.community, 'Campus Lens Club'),
  ];

  static const ties = <Tie>[
    Tie(meId, 'orientation', EdgeKind.attends),
    Tie('riya', 'orientation', EdgeKind.attends),
    Tie('kabir', 'orientation', EdgeKind.attends),
    Tie('ananya', 'orientation', EdgeKind.attends),
    Tie(meId, 'riya', EdgeKind.connected),
    Tie('riya', 'zoya', EdgeKind.questedWith),
    Tie('riya', 'meera', EdgeKind.connected),
    Tie('ishaan', 'ananya', EdgeKind.questedWith),
    Tie('rohan', 'zoya', EdgeKind.connected),
    Tie(meId, 'c_photo', EdgeKind.joined),
    Tie('zoya', 'c_photo', EdgeKind.joined),
    Tie('rohan', 'c_photo', EdgeKind.joined),
  ];

  static World get world => World(
        students: [me, ...students],
        events: events,
        attendance: attendance,
        interests: interests,
        extraNodes: extraNodes,
        ties: ties,
        quests: const [festivalQuest],
        lockedEvents: const {followUpId},
      );

  /// Builds the graph for the seeded world.
  static SocialGraph buildGraph() => world.buildGraph();
}

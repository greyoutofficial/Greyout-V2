class SafetyTip {
  final String title;
  final String description;
  final String icon;

  const SafetyTip({
    required this.title,
    required this.description,
    required this.icon,
  });
}

class SafetyTipsRegistry {
  static const List<SafetyTip> allTips = [
    SafetyTip(
      title: 'Use Filters to Hide from Classmates',
      icon: '🕵️‍♂️',
      description: 'Did something embarrassing happen at a campus event? If you vent about a public situation to a random user, there\'s a chance they might be from your college and recognize the story. To prevent this, use our VentOut Search Filters before connecting. You can explicitly exclude your own College, Batch, or Current Year to ensure your request only goes to outsiders.',
    ),
    SafetyTip(
      title: 'Keep Details Vague',
      icon: '🤫',
      description: 'When venting, avoid using real names of professors, specific course codes, or hyper-specific locations that could instantly give away your identity.',
    ),
    SafetyTip(
      title: 'Anonymous by Choice',
      icon: '🎭',
      description: 'Remember that your profile "vibes" and interests are visible. If your combination of interests is extremely unique to you, consider keeping them general.',
    ),
    SafetyTip(
      title: 'Talk in the Third Person',
      icon: '🗣️',
      description: 'When venting about highly personal or unique events, try framing the story as if it happened to someone else. For example, instead of saying "I did this embarrassing thing," say "This crazy thing happened to a friend of mine." This adds an extra layer of deniability if the listener happens to know about the event.',
    ),
  ];
}

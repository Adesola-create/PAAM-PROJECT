// This service is now integrated into ApiService
// Use ApiService.fetchDevotionals() instead

class Devotional {
  final int devotionalId;
  final String title;
  final String content;
  final String? audioUrl;
  final int daySequence;

  Devotional({
    required this.devotionalId,
    required this.title,
    required this.content,
    this.audioUrl,
    required this.daySequence,
  });

  factory Devotional.fromJson(Map<String, dynamic> json) {
    return Devotional(
      devotionalId: json['devotional_id'],
      title: json['title'],
      content: json['content'],
      audioUrl: json['audio_url'],
      daySequence: json['day_sequence'],
    );
  }
}
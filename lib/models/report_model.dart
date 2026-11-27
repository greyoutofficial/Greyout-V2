class ReportModel {
  String? reportId;
  String? reported;
  String? reportedBy;
  String? sessionId;
  String? text;
  String? postId;
  String? postTitle;
  String? postAuthorName;
  String? timeOfReport;
  String status;
  String? reportType;
  String? chatSessionId;
  String? reportedUserName;

  ReportModel({
    this.reportId,
    this.reported,
    this.reportedBy,
    this.sessionId,
    this.text,
    this.postId,
    this.postTitle,
    this.postAuthorName,
    this.timeOfReport,
    this.status = 'pending',
    this.reportType,
    this.chatSessionId,
    this.reportedUserName,
  });

  factory ReportModel.fromJson(Map<dynamic, dynamic> json) {
    return ReportModel(
      reportId: json['reportId'] as String?,
      reported: json['reported'] as String?,
      reportedBy: json['reportedBy'] as String?,
      sessionId: json['sessionId'] as String?,
      text: json['text'] as String?,
      postId: json['postId'] as String?,
      postTitle: json['postTitle'] as String?,
      postAuthorName: json['postAuthorName'] as String?,
      timeOfReport: json['timeOfReport'] as String?,
      status: json['status'] as String? ?? 'pending',
      reportType: json['reportType'] as String?,
      chatSessionId: json['chatSessionId'] as String?,
      reportedUserName: json['reportedUserName'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reportId': reportId,
      'reported': reported,
      'reportedBy': reportedBy,
      'sessionId': sessionId,
      'text': text,
      'postId': postId,
      'postTitle': postTitle,
      'postAuthorName': postAuthorName,
      'timeOfReport': timeOfReport,
      'status': status,
      'reportType': reportType,
      'chatSessionId': chatSessionId,
      'reportedUserName': reportedUserName,
    };
  }
}

import PostureCore

extension PostureIssue {
    var title: String {
        switch self {
        case .leftShoulderRaised: "왼쪽 어깨 올라감"
        case .rightShoulderRaised: "오른쪽 어깨 올라감"
        case .headTiltedLeft: "고개 왼쪽 기울어짐"
        case .headTiltedRight: "고개 오른쪽 기울어짐"
        case .headForward: "거북목 (머리 앞으로)"
        case .slouching: "구부정함 (머리 처짐)"
        case .leaningIn: "화면 쪽으로 기울어짐"
        }
    }
}

extension Set where Element == PostureIssue {
    var joinedTitles: String {
        PostureIssue.allCases
            .filter(contains)
            .map(\.title)
            .joined(separator: ", ")
    }
}

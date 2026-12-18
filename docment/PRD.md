# 📄 제품 요구사항 명세서 (PRD) - 임대소문 모바일

## 1. 📌 제품 개요

### 1.1 개요

* 여러 공사의 임대주택 공고 정보를 간편하게 확인하고, 공고 저장 및 푸시 알림 기능을 제공하는 **모바일 애플리케이션**

* 지원 목록:
  * 서울(SH)
  * 경기(GH)
  * 인천도시공사(IH)
  * 부산도시공사(BMC)

### 1.2 플랫폼

- Android 7.0 이상(최소 API 24, 타깃 API 36)
- iOS 15.0 이상(UIScene)

### 1.3 주요 사용자

- 청년/신혼부부 등 임대주택 관심자
- 임대주택 입주 대기자

## 2. 📦 기술 스택

| 구성 요소 | 기술 |
| ----- | ------------------------------- |
| 프론트엔드 | Flutter + Riverpod |
| 백엔드 | Firebase Cloud Functions |
| 인증 | Firebase Auth |
| DB | Firebase Firestore (NoSQL) |
| 푸시 알림 | Firebase Cloud Messaging (FCM) |
| 주기 작업 | Google Cloud Scheduler |
| 키 관리 | Firebase Remote Config + Google Secret Manager |
| 테스트 | Flutter + Firebase Emulator Suite |
| 디자인 | Figma + UX Pilot |

## 3. 🛠️ 기능 명세

### 3.1 임대공고 크롤링

* **조건**: Google Cloud Scheduler에 설정된 일정에 따라 실행
* **대상**: 공사 별 임대공고 목록 페이지
* **저장 항목**: 제목, 부서, 등록일, 조회수
* **표시 항목**: -
* **기능**:
  * 공사 별 임대공고 리스트, 상세 페이지 크롤링 및 저장
  * 정기 수집한 SH·GH·BMC 신규 공고를 알림 수신에 동의한 기기로 전송
* **구현 방식**:
  * Firebase Cloud Functions - 관련 API
  * Firebase Firestore - 데이터 관리
  * Firebase Cloud Messaging - 푸시 알림
  * Google Cloud Scheduler - 주기 작업

### 3.2 임대공고 리스트

* **조건**: 메인 페이지 접속 시
* **대상**: 모든 사용자
* **저장 항목**: -
* **표시 항목**: 임대공고 리스트, 순서 변경 버튼
* **기능**:
  * 공사별 최근 수집 공고 최대 10건을 게시판 번호 내림차순으로 표시
  * 임대공고 별 제목, 부서, 등록일, 조회수
  * 공사 리스트 순서 변경
* **구현 방식**
  * Flutter - 데이터 출력
  * Firebase Cloud Functions - 관련 API
  * Firebase Firestore - 데이터 관리

### 3.3 임대공고 상세

* **조건**: 임대공고 클릭 시
* **대상**: 모든 사용자
* **저장 항목**: 임대공고 (회원 기능)
* **표시 항목**: 임대공고 상세 내용, 공고 열기 버튼, 저장 버튼
* **기능**:
  * 임대공고 상세 페이지 내용 출력
  * 첨부파일 미리보기 웹뷰(내부)
  * 공고보기 원본링크 웹뷰(외부)
  * 공고 저장하기 (회원 기능)
* **구현 방식**
  * Flutter - 데이터 출력
  * Firebase Cloud Functions - 관련 API
  * Firebase Firestore - 데이터 관리

#### 부산도시공사 문서 미리보기

[뷰어 주소 처리 코드](../lib/src/core/services/bmc_viewer.dart)는 BMC 변환 링크를 열 때마다 HTTPS로 새 미리보기 주소를 조회한다. 앱 API 키를 전달하지 않는다. 변환 응답은 BMC 호스트의 `/skin/doc.html` 경로에 `fn`과 `rs`가 모두 있어야 한다. 기존 BMC 뷰어 링크도 HTTPS로 연다. [문서 뷰어](../lib/src/ui/pages/webview/document_viewer.dart)는 로드 실패 시 오류와 다시 시도 버튼을 표시한다.

### 3.4 임대공고 저장 리스트

* **조건**: 저장됨 페이지 접속 시
* **대상**: 로그인 사용자. 비로그인 상태에서는 로그인 안내를 표시한다.
* **저장 항목**: -
* **표시 항목**: 저장된 공고 리스트, 공사 필터
* **기능**:
  * 저장된 공고 리스트 출력
  * 전체 / SH / GH / IH / BMC 필터
  * 10건씩 추가 조회
* **구현 방식**
  * Flutter - 데이터 출력
  * Firebase Cloud Functions - 관련 API
  * Firebase Firestore - 데이터 관리

### 3.5 사용자 관리

* **조건**: 내정보 페이지 접속 시
* **대상**: 모든 사용자. 계정 변경과 탈퇴는 로그인 후 이용한다.
* **저장 항목**: -
* **표시 항목**: -
* **기능**:
  * 로그인
  * 공고 알림
  * 닉네임 설정 기능 (회원 기능)
  * 로그아웃
  * 회원 탈퇴
* **구현 방식**
  * Flutter - 데이터 출력
  * Firebase Auth - 인증
  * Firebase Cloud Functions - 관련 API
  * Firebase Firestore - 데이터 관리

## 4. 📱 Flutter 앱 구조

### 4.1 주요 프론트엔드 스펙

- Flutter 3.32.5 빌드 기준
- Dart SDK 제약 `^3.7.2`
- Riverpod (상태 관리)
- MVVM (Model-View-ViewModel)
- Firebase 연동 (Auth, Firestore, Remote Config, Messaging)
- 주요 패키지: firebase, go_router, freezed, dio, shared_preferences, flutter_secure_storage, flutter_svg, intl, shimmer, webview_flutter
- Pretendard 폰트 적용

### 4.2 디렉토리

```bash
android/                        # Android 빌드 및 환경 채널
ios/                            # Xcode 스킴과 UIScene
scripts/build-release.sh        # 운영 산출물 생성
lib
├── main.dart                    # 앱 엔트리 포인트
└── src
    ├── core
    │   ├── constants            # 상수 (route path)
    │   ├── enums                # enum (log, notice)
    │   ├── helpers              # 서비스 유틸
    │   ├── providers            # 전역 프로바이더
    │   ├── router               # 라우터 설정
    │   ├── services             # 서비스 로직
    │   ├── theme                # 앱 테마
    │   └── utils                # 공통 유틸
    ├── data
    │   ├── models               # 모델 클래스
    │   ├── providers            # 데이터 프로바이더 (user)
    │   ├── repositories         # 데이터 처리
    │   └── sources
    │       ├── local            # 데이터 로컬 소스 (SharedPreferences)
    │       └── remote           # 데이터 리모트 소스 (Dio)
    └── ui
        ├── components           # 최소 단위 UI
        │   ├── badge
        │   ├── button
        │   ├── field
        │   └── switch
        ├── pages                # 페이지 단위 UI
        │   ├── dialog
        │   ├── home
        │   │   └── widgets      # 페이지 위젯
        │   ├── log
        │   ├── notice
        │   │   ├── state
        │   │   └── widgets
        │   ├── profile
        │   │   └── widgets
        │   ├── saved
        │   │   └── widgets
        │   └── webview
        └── widgets              # 공통 사용 위젯
            ├── app_bar
            ├── card
            ├── dev_tools
            ├── dialog
            ├── error
            ├── footer
            ├── loading
            ├── login
            ├── nav
            └── toast
```

### 4.3 페이지 구성
* **Nav**: 공통 바텀 네비
  * Home, Saved, Profile 구성
* **Home**: 임대공고 리스트 페이지
  * 임대공고 리스트(*3.2)
* **Notice**: 임대공고 상세 페이지
  * 임대공고 상세(*3.3)
* **Saved**: 저장된 공고 페이지
  * 게시글 리스트(*3.4)
* **Profile**: 내정보 페이지
  * 사용자 관리(*3.5)

## 5. 🗃️ Firestore 구조

### sh, gh, bmc, ih (공고)

공고는 공사별 컬렉션에 저장합니다. BMC는 새 게시판의 `dataSid` 앞에 `bmc`를 붙여 문서 ID를 만듭니다. 기존 문서는 삭제하지 않습니다.

```
/{corporation}/{noticeId}
  - id: string           // 공고 ID (예: sh287910, gh63563)
  - seq: string          // 원본 사이트의 공고 번호
  - no: number           // 게시판 번호(목록상 번호)
  - title: string        // 공고 제목
  - department: string   // 담당 부서명
  - regDate: number      // 등록일 (UTC 자정 기준 Unix 밀리초)
  - hits: number         // 조회수
  - corporation: "sh" | "gh" | "bmc" | "ih" // 공사 구분
  - createdAt: timestamp // 마지막 수집 시각 (Firestore serverTimestamp)
  - files: array         // 첨부파일 목록 [{ fileName, fileLink, ... }]
  - contents: array      // 상세 본문 내용 (문단별 배열)
  - link: string         // 원본 상세 페이지 링크
```

### log (크롤링 로그)

공사별 마지막 수집 성공 시각을 `/log/{corp}`에 기록합니다.

```
/log/{corp}
  - timestamp: timestamp   // 크롤링 실행 시각 (Firestore serverTimestamp)
  - message: string        // 로그 메시지 (예: 'SH notices scraped successfully')
```

### fcm (푸시 토큰)

FCM 토큰 정보는 `/fcm/{token}` 문서에 저장됩니다.

```
/fcm/{token}
  - token: string         // FCM 토큰 (문서 ID)
  - userId: string|null   // 사용자 ID (옵션)
  - device: string|null   // 디바이스 정보 (옵션)
  - allowed: boolean      // 푸시 알림 허용 여부 (최초 등록 시 미지정하면 false)
  - createdAt: timestamp  // 등록/갱신 시각 (Firestore serverTimestamp)
```

### save (저장된 공고)

사용자가 저장한 공고 정보는 `/save/{userId_noticeId}` 문서에 저장됩니다.

```
/save/{userId_noticeId}
  - userId: string         // 사용자 ID
  - noticeId: string       // 공고 ID
  - corporation: "sh" | "gh" | "bmc" | "ih" // 공사 구분
  - createdAt: timestamp   // 저장 시각 (Firestore serverTimestamp)
```

## 6. 🔁 Google Cloud Scheduler 흐름 요약

### 크롤링 함수

1. Google Cloud Scheduler가 `scrapeNotices`를 POST로 호출한다. 실제 실행 시간은 Scheduler 설정을 따른다.
2. SH·GH·BMC의 목록과 상세를 수집한다. IH는 서버 연결 문제로 임시 제외한다. IH의 기존 공고와 마지막 성공 시각은 유지하며 로컬 수집은 가능하다. BMC는 목록의 `dataSid`를 사용하고 본문과 첨부파일을 상세 페이지에서 추출한다.
3. 기관별로 공고와 성공 시각을 같은 Firestore 트랜잭션에 저장한다. 실패한 기관의 기존 데이터와 성공 시각은 유지한다.
4. 발송 대상 기관에서 처음 저장하는 공고만 수신 동의 기기에 알린다. IH·BMC는 게시일이 2026년 12월 19일 이후인 공고(당일 포함)부터 적용한다. 그 이전 공고는 목록을 복구해도 알리지 않는다.
5. 일부 기관만 실패하면 성공한 기관의 결과와 `failedCorporations`를 반환한다. 실행 대상 세 기관이 모두 실패하면 HTTP 500을 반환한다.

## 7. 🔗 API 명세

- API 목록은 [api_spec.md](api_spec.md) 참조

## 8. 앱 인증과 장애 확인

1. [Dio 인터셉터](../lib/src/core/services/dio_service.dart)가 첫 API 요청 전에 `flutter_secure_storage`에 저장한 값을 확인한다. 값이 없으면 Remote Config의 `imdaesomun_api_key`를 가져온다. 동시에 시작한 요청은 한 번의 조회 결과를 공유한다.
2. 앱은 `x-imdaesomun-api-key` 헤더를 보낸다. 서버는 Secret Manager의 `IMDAESOMUN_API_KEY`와 대조한다. 앱에 전달되는 값이므로 관리자 권한 확인에는 별도의 인증이 필요하다.
3. 인증 거부 시 [갱신 조건](api_spec.md)에 맞는 경우에만 새 키로 한 번 재시도한다. 일반 403이나 같은 키로 반복 요청하지 않는다.

| 증상 | 확인할 항목 |
| --- | --- |
| 첫 실행에서 여러 기관의 목록이 모두 실패 | 선택한 환경의 `API_URL`, Firebase 앱 설정, Remote Config 조회 성공 여부와 게시 상태를 확인한다. |
| 웹은 정상이고 앱만 401을 반환 | 웹은 App Check를 사용할 수 있다. Remote Config와 배포된 함수가 참조하는 Secret Manager 버전이 일치하는지 확인한다. 키 원문은 로그나 이슈에 남기지 않는다. |
| 일부 기관의 공고만 오래됨 | `getLatestScrapeTs`의 기관별 시각과 수집 결과의 `failedCorporations`를 확인한다. |
| 공고는 열리지만 BMC 첨부파일만 실패 | 변환 주소와 뷰어 경로, 필수 매개변수를 확인한다. 앱 인증 헤더는 BMC에 보내지 않는다. |

## 9. 배포 전 기기 확인

| 확인할 동작 | 기대 결과 |
| --- | --- |
| iOS와 Android에서 앱을 처음 실행 | 첫 화면에서 공고가 표시되고 키 없이 API를 호출하지 않는다. |
| BMC 공고의 미리보기 지원 첨부파일 선택 | 문서가 표시된다. 네트워크 오류가 발생하면 연결 복구 후 다시 시도할 수 있다. |
| 로그인 후 저장·필터 변경·삭제 | 저장함의 전체 수와 해당 공사 건수가 동작에 맞게 바뀐다. |
| IH·BMC 신규 공고 알림을 눌러 앱 실행 | 알림의 `data.noticeId`에 해당하는 공고 상세 화면이 열린다. |
| 알림 허용 후 앱 재실행 | 토큰 재등록만으로 기존 동의가 해제되지 않는다. |

[빌드 안내](../README.md)에 따라 운영 파일을 생성한 후 두 플랫폼의 버전명과 빌드 번호를 `pubspec.yaml`과 대조한다.

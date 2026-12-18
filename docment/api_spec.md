# 임대소문 모바일 API 연동 안내

서버 계약은 [모노레포 API 명세](https://github.com/gijang-jmj/imdaesomun-monorepo/blob/main/documents/API_SPEC.md)와 [Functions 구현](https://github.com/gijang-jmj/imdaesomun-monorepo/blob/main/functions/index.js)에서 관리한다. 아래 응답 예시는 주요 필드만 표시한다.

## 기본 URL

[앱의 Dio 설정](../lib/src/core/providers/dio_provider.dart)은 선택된 환경 파일의 `API_URL`을 사용한다. 운영 기본 주소는 다음과 같다.

`https://asia-northeast1-imdaesomun.cloudfunctions.net`

## 인증

모바일 앱은 `x-imdaesomun-api-key` 헤더에 API Key를 담는다. 웹은 `X-Firebase-AppCheck` 헤더에 Firebase App Check 토큰을 담는다.

| 요청 | 서버 응답 |
|---|---|
| 모바일 키가 유효하거나, 키 없이 유효한 웹 토큰을 보낸 경우 | 인증 후 요청 처리 |
| 인증 정보가 없거나 모바일 키가 잘못된 경우 | 401 Unauthorized |
| 모바일 키 없이 유효하지 않은 App Check 토큰을 보낸 경우 | 403 Forbidden |

[모바일 인터셉터](../lib/src/core/services/dio_service.dart)는 첫 요청 전에 저장된 키를 확인한다. 캐시가 비어 있으면 Remote Config의 `imdaesomun_api_key`를 한 번 조회해 동시 요청이 결과를 공유한다. 조회에 실패하거나 값이 비어 있으면 요청을 중단한다.

- 401 또는 구버전 서버의 403 중 `error`가 `Missing App Check token or invalid API Key`인 경우에만 갱신을 시도한다.
- 거절된 값과 다른 키를 받으면 원래 요청을 한 번만 재시도한다. 다른 403은 그대로 반환한다.
- 일부 구버전 앱은 401을 받은 뒤 최초 키를 조회하므로 서버는 인증 정보가 없을 때 401을 유지한다.

GET은 쿼리 매개변수, POST는 JSON 본문을 사용한다. 잘못된 요청 값은 400, 지원하지 않는 HTTP 메서드는 404가 될 수 있다. 오류 응답에는 `error` 문자열이 들어 있다.

---

## 1. 공고 관련

### 1.1. 공고 크롤링 실행

* **엔드포인트**: `/scrapeNotices`
* **메서드**: `POST`
* **설명**:
  * 예약 및 수동 호출 모두 SH·GH·BMC를 수집한다. IH는 임시 제외하고 기존 공고와 마지막 성공 시각을 유지한다. `getIhNotices`는 계속 사용할 수 있다.
  * 수집 대상 기관의 공고를 처음 저장하면 알림을 허용한 기기에 FCM을 발송한다. IH·BMC는 게시일이 2026-12-19 이상인 공고부터 적용한다.
  * 제외 중에는 `newIhNotices`가 0이고 `skippedCorporations`에 `ih`가 포함된다. IH는 `failedCorporations`에 포함하지 않는다. 알림의 `data.noticeId`는 공고 상세 조회에 사용한다.
  * 기관별 실패를 격리한다. 일부 실패 시 HTTP 200으로 응답하며 `failedCorporations`에 실패한 기관 코드(예: `["bmc"]`)를 추가한다. 해당 기관의 신규 건수는 0이며 마지막 성공 시각은 유지한다. 전체 수집 실패 시 HTTP 500으로 응답한다.
* **요청 바디**: 없음
* **성공 응답** (`200`):

  ```json
  {
    "message": "Notices scraped and saved successfully.",
    "newShNotices": 1,
    "newGhNotices": 0,
    "newBmcNotices": 2,
    "newIhNotices": 0,
    "skippedCorporations": ["ih"]
  }
  ```
* **실패 응답** (`500`):

  ```json
  {
    "error": "Failed to scrape notices."
  }
  ```

### 1.2 \~ 1.5. 각 공사별 공고 조회

* SH 공사: `/getShNotices`

* GH 공사: `/getGhNotices`

* BMC (부산도시공사): `/getBmcNotices`

* IH (인천도시공사): `/getIhNotices`

* **메서드**: `GET`

* **설명**: 해당 공사에서 `createdAt` 내림차순으로 최대 10건 조회. 앱은 받은 목록을 `no` 내림차순으로 정렬한다.

* **요청 파라미터**: 없음

* **성공 응답 예시 (`200`)**:

  ```json
  [
    {
      "id": "sh287910",
      "title": "[골드타워] 당첨세대 주택공개 및 사전점검 안내",
      "department": "관악주거안심종합센터",
      "regDate": 1746576000000,
      "hits": 1224,
      "corporation": "sh"
    }
  ]
  ```

* **실패 응답 (`500`)**:

  ```json
  {
    "error": "Failed to fetch SH notices."
  }
  ```

### 1.6. 공고 ID로 단일 조회

* **엔드포인트**: `/getNoticeById`
* **메서드**: `GET`
* **설명**: 공고 ID의 접두사로 공사 컬렉션을 선택해 단일 공고를 조회한다. BMC 공고 예시는 `bmc800752`다.
* **쿼리 파라미터**:

  * `noticeId` (필수): 공고 ID (예: `sh287910`)
* **성공 응답 (`200`)**:

  ```json
  {
    "collection": "sh",
    "id": "sh287910",
    "title": "[골드타워] 당첨세대 주택공개 및 사전점검 안내"
  }
  ```
* **오류 응답**:

  * `400`: `{ "error": "Missing parameter." }`
  * `404`: `{ "error": "Notice not found." }`
  * `500`: `{ "error": "Failed to fetch notice." }`

---

## 2. 저장된 공고 관련

### 2.1. 공고 저장

* **엔드포인트**: `/saveNotice`
* **메서드**: `POST`
* **설명**: 사용자(회원) 공고 저장 기능
* **요청 바디**:

  ```json
  {
    "noticeId": "sh287910",
    "userId": "user_firebase_uid"
  }
  ```
* **성공 응답 (`200`)**:

  ```json
  {
    "message": "Notice saved."
  }
  ```
* **오류 응답**:

  * `400`: `{ "error": "Missing parameter." }`
  * `404`: `{ "error": "Notice not found." }`
  * `500`: `{ "error": "Failed to save notice." }`

### 2.2. 공고 삭제

* **엔드포인트**: `/deleteNotice`
* **메서드**: `POST`
* **설명**: 사용자(회원)의 저장된 공고 삭제
* **요청 바디**:

  ```json
  {
    "noticeId": "sh287910",
    "userId": "user_firebase_uid"
  }
  ```
* **성공 응답 (`200`)**:

  ```json
  {
    "message": "Notice deleted."
  }
  ```

### 2.3. 공고 저장 여부 확인

* **엔드포인트**: `/getNoticeSaved`
* **메서드**: `GET`
* **쿼리 파라미터**:

  * `noticeId` (필수)
  * `userId` (필수)
* **성공 응답 (`200`)**:

  ```json
  {
    "saved": true
  }
  ```

### 2.4. 저장된 공고 목록 조회

* **엔드포인트**: `/getSavedNotices`
* **메서드**: `GET`
* **쿼리 파라미터**:

  * `userId` (필수)
  * `corporation` (선택) 항목은 `sh`, `gh`, `bmc`, `ih` 중 하나다. 생략하면 전체를 조회한다.
  * `limit` (선택, 기본 10, 최대 50)
  * `offset` (선택, 기본 0)

저장 시각 내림차순으로 반환한다. 원본 공고가 사라지면 반환된 공고 수가 페이지 크기보다 작을 수 있다. 다음 요청에는 `hasMore`가 참일 때 응답의 `nextOffset`을 사용한다. 공사별 건수와 전체 건수는 필터를 적용하기 전의 저장함 기준이다.

아래는 `limit=1`로 첫 페이지를 요청한 예시다.

* **성공 응답 (`200`)**:

  ```json
  {
    "notices": [{ "id": "sh287910", "collection": "sh" }],
    "hasMore": true,
    "nextOffset": 1,
    "totalFetched": 1,
    "totalCount": 25,
    "shCount": 15,
    "ghCount": 5,
    "bmcCount": 3,
    "ihCount": 2
  }
  ```

---

## 3. FCM & 푸시 알림

### 3.1. FCM 토큰 등록

* **엔드포인트**: `/registerFcmToken`
* **메서드**: `POST`
* **설명**: 기기 토큰을 등록하거나 갱신한다. `token`은 필수이며 `userId`, `device`, `allowed`는 선택 사항이다. 재등록 시 `allowed=false`가 전달되어도 기존 동의는 유지된다. 수신 거부는 `/setPushAllowed`를 사용한다.
* **요청 바디**:

  ```json
  {
    "token": "fcm_device_token",
    "userId": "user_firebase_uid",
    "device": "device_info_string",
    "allowed": true
  }
  ```
* **성공 응답**:

  ```json
  {
    "message": "Token registered/updated."
  }
  ```

### 3.2. 푸시 알림 허용 여부 조회

* **엔드포인트**: `/getPushAllowed`
* **메서드**: `POST`
* **요청 바디**:

  ```json
  {
    "token": "fcm_device_token"
  }
  ```
* **응답 (`200`)**:

  ```json
  {
    "allowed": true
  }
  ```

### 3.3. 푸시 알림 허용 설정

* **엔드포인트**: `/setPushAllowed`
* `token`과 불리언 `allowed`가 필요하다. `userId`와 `device`는 선택 사항이다.
* **메서드**: `POST`
* **요청 바디**:

  ```json
  {
    "token": "fcm_device_token",
    "allowed": false,
    "userId": "user_firebase_uid",
    "device": "device_info_string"
  }
  ```
* **응답 (`200`)**:

  ```json
  {
    "message": "Push allowed updated."
  }
  ```

### 3.4. 수신 동의 기기에 FCM 전송 (관리자 전용)

* **엔드포인트**: `/sendFcmToAll`
* `title`과 `body`는 비어 있지 않은 문자열이다. 선택 항목 `data`는 각 값이 문자열인 객체다.
* **추가 인증**: 기존 앱 인증과 함께 `Authorization: Bearer <Firebase ID token>`이 필요하다. 토큰의 `admin` 클레임이 `true`여야 한다. 관리자 권한이 없으면 403을 반환한다. 크롤러 내부의 자동 알림은 이 HTTP 경로를 사용하지 않는다.
* **메서드**: `POST`
* **요청 바디**:

  ```json
  {
    "title": "중요 공지",
    "body": "새로운 업데이트를 확인하세요.",
    "data": { "screen": "updates" }
  }
  ```
* **응답 (`200`)**:

  ```json
  {
    "message": "FCM sent to all tokens.",
    "successCount": 500,
    "failureCount": 5,
    "deletedTokens": 2
  }
  ```

---

## 4. 시스템

### 4.1. 마지막 크롤링 시간 조회

* **엔드포인트**: `/getLatestScrapeTs`
* **메서드**: `GET`
* **설명**: 기관별 마지막 수집 성공 시각을 반환한다. 기록이 없는 기관은 `null`이며 네 기관 모두 기록이 없으면 404를 반환한다.
* **응답 (`200`)**:

  ```json
  {
    "sh": { "_seconds": 1752246000, "_nanoseconds": 0 },
    "gh": { "_seconds": 1752246000, "_nanoseconds": 0 },
    "bmc": { "_seconds": 1752246000, "_nanoseconds": 0 },
    "ih": { "_seconds": 1752246000, "_nanoseconds": 0 }
  }
  ```

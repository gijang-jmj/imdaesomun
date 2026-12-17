# 임대소문 API 명세서

## 기본 URL

`https://asia-northeast1-imdaesomun.cloudfunctions.net`

## 인증

모바일 앱은 `x-imdaesomun-api-key` 헤더에 API Key를 담는다. 웹은 `X-Firebase-AppCheck` 헤더에 Firebase App Check 토큰을 담는다.

| 요청 | 서버 응답 |
|---|---|
| 모바일 키가 유효하거나, 키 없이 유효한 웹 토큰을 보낸 경우 | 인증 후 요청 처리 |
| 인증 정보가 없거나 모바일 키가 잘못된 경우 | 401 Unauthorized |
| 모바일 키 없이 유효하지 않은 App Check 토큰을 보낸 경우 | 403 Forbidden |

기존 모바일 앱은 401을 받아야 최초 키를 조회하므로 인증 정보 누락 시 401을 유지한다.

---

## 1. 공고 관련

### 1.1. 공고 크롤링 실행

* **엔드포인트**: `/scrapeNotices`
* **메서드**: `POST`
* **설명**: 
  * 전체 공사(SH, GH, BMC, IH)의 공고 크롤링
  * SH·GH에서 신규 공고를 저장하면 알림을 허용한 기기에 FCM 발송
  * 기관별 실패를 격리한다. 일부 실패 시 HTTP 200으로 응답하며 `failedCorporations`에 실패한 기관 코드(예: `["bmc"]`)를 추가한다. 해당 기관의 신규 건수는 0이며 마지막 성공 시각은 유지한다. 전체 수집 실패 시 HTTP 500으로 응답한다.
* **요청 바디**: 없음
* **성공 응답** (`200`):

  ```json
  {
    "message": "Notices scraped and saved successfully.",
    "newShNotices": 1,
    "newGhNotices": 0,
    "newBmcNotices": 2,
    "newIhNotices": 0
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

* **설명**: 해당 공사에서 가장 최근의 공고 10건 조회

* **요청 파라미터**: 없음

* **성공 응답 예시 (`200`)**:

  ```json
  [
    {
      "id": "sh287910",
      "title": "[골드타워] 당첨세대 주택공개 및 사전점검 안내",
      "department": "관악주거안심종합센터",
      "regDate": 1746543600000,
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
* **설명**: 모든 공사 콜렉션에서 단일 공고 조회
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
  * `corporation` (선택): 필터링 용
  * `limit` (선택, 기본 10, 최대 50)
  * `offset` (선택, 기본 0)
* **성공 응답 (`200`)**:

  ```json
  {
    "notices": [ { "id": "sh287910", ... } ],
    "hasMore": true,
    "nextOffset": 10,
    "totalFetched": 10,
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
* **설명**: 디바이스의 FCM 토큰 등록 및 갱신
* **요청 바디**:

  ```json
  {
    "token": "fcm_device_token",
    "userId": "user_firebase_uid", // 선택
    "device": "device_info_string", // 선택
    "allowed": true // 선택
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
* **메서드**: `POST`
* **요청 바디**:

  ```json
  {
    "token": "fcm_device_token",
    "allowed": false,
    "userId": "user_firebase_uid", // 선택
    "device": "device_info_string" // 선택
  }
  ```
* **응답 (`200`)**:

  ```json
  {
    "message": "Push allowed updated."
  }
  ```

### 3.4. 전체 사용자에게 FCM 전송 (관리자 전용)

* **엔드포인트**: `/sendFcmToAll`
* **추가 인증**: 기존 앱 인증과 함께 `Authorization: Bearer <Firebase ID token>`이 필요하다. 토큰의 `admin` 클레임이 `true`여야 한다. 관리자 권한이 없으면 403을 반환한다. 크롤러 내부의 자동 알림은 이 HTTP 경로를 사용하지 않는다.
* **메서드**: `POST`
* **요청 바디**:

  ```json
  {
    "title": "중요 공지",
    "body": "새로운 업데이트를 확인하세요.",
    "data": { "screen": "updates" } // 선택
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
* **설명**: 각 공사별 마지막 크롤링 성공 시간 타임스탬프 반환
* **응답 (`200`)**:

  ```json
  {
    "sh": { "_seconds": 1752246000, "_nanoseconds": 0 },
    "gh": { "_seconds": 1752246000, "_nanoseconds": 0 },
    "bmc": { "_seconds": 1752246000, "_nanoseconds": 0 },
    "ih": { "_seconds": 1752246000, "_nanoseconds": 0 }
  }
  ```

# 해봄이의 편지 설정 순서

[테스트 APK 1.1.4 빌드 7](https://github.com/deersoul/HBG/raw/refs/heads/main/release/HBG-1.1.4-7-firebase.apk)에는 Firebase 설정이 포함되어 있습니다. 푸시 테스트를 받으려면 **설정 → 해봄이의 편지 → 매일 저녁 8시에 받기**를 켜고 알림을 허용하세요. **이 폰에 미리 보내기**만 누르면 기기에 알림 한 통이 뜨고 구독은 켜지지 않습니다. 아래 단계는 개발자용입니다.

## 1. 해볼까 전용 Firebase 프로젝트 만들기

1. [Firebase 콘솔](https://console.firebase.google.com/)에서 **프로젝트 만들기**를 누릅니다. 이름은 해볼까로 정하고 실제 **프로젝트 ID**를 기록해 둡니다. Google 애널리틱스는 사용하지 않아도 됩니다.
2. 프로젝트 개요에서 **앱 추가 → Android**를 고릅니다. 패키지 이름에 `com.deershop.hbg`를 정확히 입력하고 앱을 등록합니다. 편지 알림에는 SHA-1을 입력하지 않아도 됩니다.
3. [Android 설정 파일](https://firebase.google.com/docs/android/setup?hl=ko)을 내려받아 프로젝트의 `android/app/google-services.json`으로 저장합니다. 파일명에 숫자나 괄호가 붙지 않게 합니다. Gradle 연결 코드는 이미 들어 있습니다.

## 2. Firebase가 연결된 앱 다시 빌드하기

설정 파일을 넣은 후 새 APK를 만들어 설치합니다. 이전에 받은 APK에는 설정이 자동으로 반영되지 않습니다. 기존 테스트 앱을 업데이트하려면 같은 테스트 키로 서명합니다. 앱에서 **설정 → 해봄이의 편지 → 매일 저녁 8시에 받기**를 켜고 알림을 허용합니다. 기본값은 꺼짐입니다.

## 3. 발송 계정 준비하기

1. [Google Cloud 콘솔](https://console.cloud.google.com/)에서 같은 프로젝트를 선택합니다. [Firebase Cloud Messaging API](https://console.cloud.google.com/apis/library/fcm.googleapis.com)가 사용 설정되어 있는지 확인합니다.
2. [IAM 및 관리자 → 서비스 계정](https://console.cloud.google.com/iam-admin/serviceaccounts)에서 발송 전용 계정(예시 `hbg-letter-sender`)을 만듭니다. [FCM 발송 권한](https://docs.cloud.google.com/iam/docs/roles-permissions/firebasecloudmessaging)인 `cloudmessaging.messages.create`만 있는 맞춤 역할을 부여합니다. 미리 정의된 역할을 사용한다면 Firebase Cloud Messaging API Admin(`roles/firebasecloudmessaging.admin`)으로 제한합니다.
3. 해당 계정에서 [키 → 키 추가 → 새 키 만들기 → JSON](https://docs.cloud.google.com/iam/docs/keys-create-delete?hl=ko)을 선택합니다. 이 파일은 **발송용 비밀 키**입니다. 프로젝트 폴더 밖에 보관하고 앱, Git 저장소, 채팅에 넣지 마세요.

## 4. GitHub에 발송 설정 등록하기

[HBG 저장소](https://github.com/deersoul/HBG)에서 **Settings → Secrets and variables → Actions**로 이동합니다.

| 위치 | 이름 | 값 |
| --- | --- | --- |
| [Secrets](https://github.com/deersoul/HBG/settings/secrets/actions) → New repository secret | `FIREBASE_FCM_SERVICE_ACCOUNT` | 3단계 발송용 서비스 계정 JSON 전체 내용 |
| [Variables](https://github.com/deersoul/HBG/settings/variables/actions) → New repository variable | `FIREBASE_PROJECT_ID` | 1단계 프로젝트 ID. 표시 이름이나 프로젝트 번호와 구분합니다. |

정기 발송은 기본으로 켜져 있습니다. 설정 점검 중에는 **Variables**에 `HBG_LETTERS_ENABLED`를 `false`로 저장하면 자동 발송을 중지할 수 있습니다. [GitHub Actions 비밀 관리 안내](https://docs.github.com/ko/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets)

## 5. 실제 발송 없이 검증하기

[Actions → Haebom letters](https://github.com/deersoul/HBG/actions/workflows/haebom-letters.yml)에서 **Run workflow → main → Run workflow**를 누릅니다. 작업이 건너뛰어지지 않았는지 확인하고 마지막 로그에서 `Validated. No notification sent.`를 찾습니다. 이 검사는 FCM 인증과 요청 형식만 확인하므로 휴대전화에 알림이 오지 않습니다. 기기 수신은 예약 발송으로 따로 확인합니다.

## 6. 저녁 편지 시작하기

[Haebom letters](https://github.com/deersoul/HBG/actions/workflows/haebom-letters.yml)는 한국 시간 매일 20시(UTC 11시)에 실행됩니다. [편지 목록](../assets/letters.txt)에서 한국 날짜에 따라 한 줄을 골라 FCM 구독 기기에 보냅니다. 발송을 중지하려면 **Variables**에서 `HBG_LETTERS_ENABLED`를 `false`로 설정합니다. `true`로 바꾸거나 변수를 삭제하면 재개됩니다. 수동 실행은 검증만 합니다.

실행과 기기 수신은 지연될 수 있으며 당일 자정이 지나면 그날 편지는 표시하지 않습니다. 공개 저장소에서 60일간 활동이 없으면 [GitHub가 예약 워크플로를 비활성화할 수 있습니다](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule). 이 경우 Actions에서 워크플로를 다시 활성화하세요.

출시 전에는 [Firebase 데이터 공개 안내](https://firebase.google.com/docs/android/play-data-disclosure?hl=ko)에 따라 설치 식별자 및 메시지 수신 관련 처리를 확인하고 개인정보처리방침과 Google Play 데이터 보안 항목에 반영합니다. 사진과 미션 후기는 발송에 사용하지 않습니다.

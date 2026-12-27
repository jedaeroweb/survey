# Jedaeroweb Survey: open source survey platform built with Ruby on Rails

[![Rails 8.1](https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white)](https://rubyonrails.org/)
[![Bootstrap 5.3](https://img.shields.io/badge/Bootstrap-5.3-7952B3?logo=bootstrap&logoColor=white)](https://getbootstrap.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-green)](license.txt)
[![Use this template](https://img.shields.io/badge/Use_this-template-blue?logo=github)](https://github.com/jedaeroweb/survey/generate)

**English** | [한국어](#한국어)

A self-hosted questionnaire app for surveys that need more than a flat list of questions. Respondents sign in and answer one question at a time, follow-up questions appear based on their answers, and you manage everything from a built-in admin panel. Your data stays in your own database.

**[Try the live demo](https://survey.jedaeroweb.co.kr)** · [Quick start](#quick-start) · [Report an issue](https://github.com/jedaeroweb/survey/issues)

![Survey question with follow-up questions shown after choosing an answer](docs/images/survey.png)

## Features

- **Conditional follow-up questions**: choosing an answer reveals its sub-questions
- **Flexible answers**: single choice, multiple choice, image answers and free-text input
- **Progress tracking**: respondents see how many questions they have answered, and can edit their answers
- **Respondent profiles**: age, sex, education, occupation, living arrangement and family, for analysis alongside the answers
- **Admin panel** with six seeded roles, from super administrator to read-only
- **Five languages**: Korean, English, Japanese, Simplified Chinese and Spanish (interface text)
- **Social login**: Google, Apple, GitHub, Facebook, Twitter, Kakao and Naver, each enabled by setting its keys
- **Light and dark themes**

| Admin dashboard | Question management |
| --- | --- |
| ![Admin dashboard](docs/images/admin.png) | ![Question list in the admin panel](docs/images/admin-questions.png) |

## Live demo

| | |
| --- | --- |
| Survey | https://survey.jedaeroweb.co.kr |
| Admin panel | https://survey.jedaeroweb.co.kr/admin |
| Email | `user1@jedaeroweb.co.kr` |
| Password | `a12345` |

The same account opens both. You can also press **Try without signing up** on the home page. The demo is shared, so please don't enter personal information.

## Quick start

You need Ruby 3.2+, Node.js with Yarn, SQLite and ImageMagick (including its development headers).

```bash
git clone https://github.com/jedaeroweb/survey.git
cd survey
bundle config set --local without production
bundle install
yarn install
bin/rails db:prepare   # creates the database and loads a sample survey
bin/dev
```

Open http://localhost:3000 and sign in with the demo account above. The admin panel is at http://localhost:3000/admin.

Run the tests with `bin/rails test`.

## Demo mode

Copy [`.env.example`](.env.example) to `.env`, set `DEMO=true` and restart the server.

- `/` becomes an introduction page, with a manual (`/manual`) and an FAQ (`/faqs`) in the menu. After login, `/` goes to the survey list (`/surveys`).
- **Try without signing up** signs in as the demo member and **clears that member's previous answers**, so every visitor starts from the first question.
- **Try the admin screen** opens the login form with the demo admin account filled in.
- The demo accounts cannot be edited or deleted. Use the `DEMO_USER_*` and `DEMO_ADMIN_*` variables to change which accounts are used.

Without `DEMO=true`, `/` is the survey list and these pages do not exist. The texts are in `config/locales/support.*.yml`. Anyone can log in while demo mode is on, so don't use it on a server with real member data.

## Make it your own

- **Survey content**: edit [`db/seeds.rb`](db/seeds.rb). Surveys themselves are currently added through seeds or the Rails console. Question categories, questions, answers and sub-questions can all be created in the admin panel.
- **Ads**: replace or empty [`app/views/layouts/_ad.html.erb`](app/views/layouts/_ad.html.erb), which contains the demo site's ad banner.
- **Text and translations**: edit the files in [`config/locales`](config/locales).
- **Social login**: set the environment variables listed in [`config/initializers/omniauth.rb`](config/initializers/omniauth.rb). The callback URL to register with each provider is `https://<your-host>/users/auth/<provider>/callback`. Providers without keys stay hidden in production; in development the buttons are shown so you can check the page.

Before going live, change the seeded accounts and their passwords.

## Tech stack

Ruby on Rails 8.1, Hotwire (Turbo and Stimulus), Bootstrap 5.3, SQLite, CanCanCan, OmniAuth and CarrierWave.

## Contributing

Bug reports, translations and pull requests are welcome. If the project is useful to you, a ⭐ helps others find it.

## 한국어

**Ruby on Rails로 만든 오픈소스 설문조사 플랫폼**입니다. 직접 서버에 설치해 쓰므로 응답 데이터를 외부 서비스에 맡기지 않아도 됩니다.

- **조건부 하위 질문**: 선택한 답변에 따라 추가 질문이 나타납니다
- **다양한 답변 형식**: 단일 선택, 복수 선택, 이미지 답변, 직접 입력
- **진행 상황 표시**: 답변한 문항 수를 보여주고, 답변을 수정할 수 있습니다
- **응답자 정보**: 나이, 성별, 학력, 직업, 동거 형태, 가족 관계를 답변과 함께 관리합니다
- **관리자 화면**: 최고관리자부터 읽기 전용까지 6가지 역할을 기본 제공합니다
- **5개 언어 화면**: 한국어, 영어, 일본어, 중국어(간체), 스페인어
- **소셜 로그인**: 카카오, 네이버, 구글, 애플, 페이스북, 트위터, GitHub

**[데모 보기](https://survey.jedaeroweb.co.kr)** · [관리자 데모](https://survey.jedaeroweb.co.kr/admin) (이메일 `user1@jedaeroweb.co.kr`, 비밀번호 `a12345`)

설치 방법은 [Quick start](#quick-start)의 명령을 그대로 따라 하면 됩니다. 설문 자체는 현재 `db/seeds.rb`나 Rails 콘솔로 추가하고, 질문 분류, 질문, 답변, 하위 질문은 관리자 화면에서 등록할 수 있습니다. 운영 전에는 기본 계정의 비밀번호를 꼭 바꾸세요.

**데모 모드**: [`.env.example`](.env.example)을 `.env`로 복사해 `DEMO=true`로 바꾸고 서버를 재시작하면 첫 화면이 서비스 안내 화면이 되고, 사용 설명서와 자주 묻는 질문 메뉴, 체험하기 버튼이 생깁니다. '가입 없이 체험하기'를 누를 때마다 체험 회원의 이전 답변은 지워집니다. 누구나 로그인할 수 있으므로 실제 회원 정보가 있는 서버에서는 켜지 마세요.

버그 제보와 기여는 [Issues](https://github.com/jedaeroweb/survey/issues)에서 환영합니다.

## License

[MIT](license.txt). Free to use, modify and distribute, including commercially.

Made by [Jedaeroweb (제대로웹)](https://www.jedaeroweb.co.kr).

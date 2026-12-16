# Las Noches — Website and Operations Documentation

## 1. Executive summary

Las Noches Limited is a co-working and gaming space in Minna, Niger State, Nigeria. The website presents the workspace, its facilities, opening hours, subscriptions and gaming options. Its main operational purpose is to sell timed workspace access, issue access/voucher codes after online payment, show live seat availability, support walk-in check-ins, and provide reporting for management.

The platform is primarily a static website backed by Supabase. Supabase stores prices, voucher codes, sessions, entries and orders. Paystack processes online payments. The front-desk and admin screens use authenticated staff access. WhatsApp is used for subscriptions and customer support.

## 2. Business details

- **Business:** Las Noches Limited
- **Location:** Minna, Niger State, Nigeria
- **Opening hours:** 8:00am–9:00pm every day
- **Primary service:** Reserved use of a workspace seat or Couch for a paid period
- **Additional service:** PS5 gaming lounge
- **Support channels:** WhatsApp and email
- **Public website:** https://lasnocheslimited.com
- **WhatsApp number:** 09036801827 / +234 903 680 1827
- **Email:** lasnocheslimited@gmail.com

## 3. Services and offerings

### 3.1 Timed workspace access

Customers can purchase workspace time online for:

- 30 minutes — ₦200
- 1 hour — ₦300
- 2 hours — ₦600
- 3 hours — ₦900
- 4 hours — ₦1,200
- 6 hours — ₦1,500
- 12 hours — ₦2,500

These are fallback prices in the public page. The database is the authoritative source, and the payment function retrieves the final price from Supabase when checkout begins.

Purchased time starts when payment completes, not when the customer arrives. A three-minute grace period is included when expiry is calculated.

### 3.2 Internet add-on

Internet access is described as an add-on or included benefit associated with workspace access. It is not represented as the primary product. Customers may use the physical workspace without internet.

After payment, the customer receives a voucher/access code and can use it to join the Las Noches Wi-Fi. The code is displayed once and should be copied or screenshot by the customer.

### 3.3 PS5 lounge

The public page advertises these games and listed prices:

- EA FC 27 — ₦500
- Formula 1 2024 — ₦1,000
- Fortnite — ₦600
- NBA 2K24 — ₦500
- GTA VI — ₦2,000

The gaming prices are informational cards only; no separate online gaming checkout is implemented on the site.

### 3.4 Weekly and monthly plans

Weekly and monthly plans are not processed through an automated checkout. Each plan opens a pre-written WhatsApp enquiry, allowing staff to discuss availability, terms and payment arrangements directly.

The refund policy notes that subscriptions may also be arranged directly and that refund terms can be confirmed in writing.

## 4. Public website features

### 4.1 Navigation

The website is a responsive single-page experience with navigation to:

- Voucher purchase
- Live seat availability
- About Las Noches
- Subscriptions
- PS5 lounge
- Facilities
- Opening hours and location
- Legal pages and contact information

On mobile, navigation collapses into a menu. On desktop, the navigation is shown across the header.

### 4.2 Opening status

The public page calculates whether Las Noches is open using Lagos time:

- Open: 8:00am to before 9:00pm
- Closed: outside those hours

The status is refreshed every minute and shown with a live/open or closed indicator.

### 4.3 Live seat board

The website shows up to 15 numbered seats. Public seat information includes:

- Free seats
- Occupied seats
- Seats ending within 15 minutes
- Closed/inactive seats

The public page counts free seats and refreshes the board every 30 seconds and through Supabase realtime updates. If Supabase or the live data library is unavailable, the board displays an offline state instead of misleading availability.

### 4.4 Space vouchers

The voucher section:

- Displays available durations and prices
- Uses database prices and labels when connected
- Hides or greys unavailable options
- Opens a bottom-sheet checkout on mobile or a modal-style sheet on desktop
- Warns customers that paid time begins after payment, not at arrival
- Redirects the customer to Paystack for payment
- Polls the order status after payment and displays the issued voucher code
- Offers copy and long-press-copy support
- Provides WhatsApp support for failed or unresolved purchases

### 4.5 Facilities

The facilities section advertises:

- Backup power
- High-speed Wi-Fi
- Ergonomic seating
- Spacious desks

### 4.6 Legal and support pages

The website contains:

- Terms and Conditions
- Privacy Policy
- Refund Policy
- Contact page

## 5. Online purchase journey

1. The customer selects a workspace duration.
2. The browser sends only the selected duration to the Supabase `create-payment` function.
3. The function reads the true price and stock status from Supabase.
4. It creates a unique order reference beginning with `ln_`.
5. It initializes a Paystack NGN transaction.
6. The customer completes payment on Paystack.
7. Paystack sends a signed webhook to Supabase.
8. The webhook validates the signature and payment amount.
9. Supabase issues one unused voucher of the purchased duration.
10. A public customer entry is created for that day under the `Online` receptionist session.
11. The customer is redirected back and the `order-status` function displays or verifies the code.
12. The customer receives the voucher code once and saves it.

If the webhook is delayed, the order-status function verifies the transaction directly with Paystack and can issue the code as a fallback.

## 6. Front-desk system

The front-desk interface is available from `recep.html`. It is a staff screen for daily operations.

### 6.1 Staff authentication

- Staff enter a PIN.
- The PIN is the password for a fixed Supabase staff account.
- Supabase authentication creates the staff session and JWT.
- Staff enter the date and their name to start or resume a shift.
- Sessions are stored in browser session storage during use.

### 6.2 Shift/session management

The desk maintains a reception session by:

- Session date
- Receptionist name
- Stored Supabase session ID

Changing the date allows staff to create or reopen a session for another date.

### 6.3 Seat map

The front desk displays 15 seats plus an assigned Couch option for online entries.

Seat states include:

- Free
- Occupied
- Closed/inactive
- Selected for check-in

Occupied seats show remaining time and a depleting timer ring.

### 6.4 Voucher selection

A receptionist can:

- See unused, synchronized vouchers grouped by duration
- Select a duration and then a voucher code
- Enter a voucher manually if Omada/controller synchronization is unavailable
- Select a manual duration from 1, 2, 3, 4, 6 or 8 hours
- Enter a custom time-in value

### 6.5 Check-in

For a selected seat, staff enter:

- Voucher code
- Duration
- Time in
- Amount paid

The `claim_voucher_and_log_entry` database function:

- Claims the voucher
- Prevents duplicate use
- Prevents duplicate occupation of a seat
- Creates a check-in entry
- Applies the paid duration and expiry calculation

Manual vouchers are added to the database when no matching voucher record already exists.

### 6.6 Today's log

The log shows:

- Voucher code
- Seat or Couch
- Entry time
- Expected expiry time
- Amount paid

Online entries initially have no seat. Staff can assign each online entry to Seat 1–15 or Couch 16. The system prevents assigning an already occupied seat.

### 6.7 Voucher synchronization status

The desk reads the `sync_state` table. If synchronization:

- Has never run, staff are told to enter codes manually
- Has not succeeded within five minutes, the ribbon warns that vouchers may be stale
- Is current, the desk reports the latest sync time and synchronized voucher count

### 6.8 Expiry notifications

The desk can request browser notification permission. It monitors occupied seats and can provide:

- A 5-minute warning before expiry
- A time-up notification
- In-page toasts
- An alert sound
- OS notifications through the service worker

A session-specific set prevents the same warning or completion alert from repeating.

### 6.9 Live updates

The front desk subscribes to Supabase realtime changes for entries and vouchers. It refreshes seat status, the daily log and available voucher codes when the database changes.

## 7. Admin reporting system

The admin interface is available from `admin.html`.

### 7.1 Authentication

The admin is an email-and-password Supabase authenticated account. A valid staff/admin session opens the dashboard.

### 7.2 Dashboard headline metrics

The dashboard shows:

- Today's check-in count
- Today's collected revenue
- All-time visitor/check-in count
- All-time revenue
- Number of active days
- Number of vouchers currently marked `in_use`

Lifetime metrics are read from the `lifetime_stats` view/table exposed by Supabase.

### 7.3 Reporting periods

Presets include:

- Today
- 7 days
- 30 days
- 90 days
- 6 months
- 1 year

Custom dates can also be selected. Reports are limited to a maximum range of 365 days.

### 7.4 Summary metrics

The selected report provides:

- Number of customers/check-ins
- Revenue
- Most popular voucher duration
- Busiest day
- Activity day count
- Average spend

### 7.5 Entry table

The report table includes:

- Entry date
- Voucher code
- Seat number
- Time in
- Time out
- Duration
- Amount paid

### 7.6 Exports

Reports can be downloaded as:

- Raw CSV
- Summary CSV
- Excel workbook (.xlsx)
- PDF

The Excel/PDF/CSV files are generated in the browser and downloaded to the user's device.

## 8. Technical architecture

### 8.1 Front end

- Plain HTML
- CSS and embedded page-specific styles
- Vanilla JavaScript
- No front-end framework or build system visible in the workspace
- Responsive, mobile-first design
- Google Fonts
- Supabase JavaScript SDK

### 8.2 Backend

- Supabase database and authentication
- Supabase Edge Functions in Deno/TypeScript
- Supabase Realtime
- Supabase RPC/database functions
- Row-level security for selected tables
- Paystack API

### 8.3 Hosting and PWA

- Public hosting appears to use Netlify-style static deployment
- A web app manifest describes the front desk as an installable app
- A service worker caches the app shell
- Supabase requests are intentionally not served from cache
- Notifications can operate through the service worker

## 9. Database model

### 9.1 Principal tables and views

- `pricing` — active plans, durations and Naira prices
- `orders` — online purchase lifecycle and voucher assignment
- `vouchers` — access codes and their usage/sync status
- `entries` — customer check-ins, duration, paid amount and expiry
- `sessions` — front-desk shifts by date and receptionist
- `seats` — physical seat records
- `seat_status` — public/desk derived seat occupancy view
- `capacity` — public total-seat and occupied-seat counts
- `sync_state` — last Omada/voucher synchronization result
- `lifetime_stats` — historical totals for admin metrics

The public page can read active pricing and seat/voucher availability as defined by grants and RLS policies.

### 9.2 Voucher lifecycle

Typical statuses:

- `unused` — available for issue or walk-in claim
- `in_use` — claimed by a walk-in or online purchase
- Other expiration/sync fields may describe whether the external controller considers the code expired

Voucher codes are assigned from the database using skip-locking to reduce the chance of simultaneous purchases assigning the same code.

### 9.3 Order lifecycle

Typical statuses:

- `pending` — checkout started and payment not confirmed
- `paid` — successful verified payment and voucher issued
- `failed` — amount mismatch or failed payment
- `sold_out` — no matching unused voucher was available

### 9.4 Entry expiry

An entry expiry is calculated from:

- Entry date
- Time in
- Purchased duration
- Three-minute grace period
- Africa/Lagos timezone

The expiry is stored as an ordinary database value so desk and public availability can use it.

## 10. Supabase Edge Functions

### 10.1 `create-payment`

Responsibilities:

- Accept a duration
- Read the database price
- Check unused stock
- Create a pending order
- Initialize Paystack in NGN
- Return the hosted checkout URL and order reference

No customer name, email or phone is collected by the website. Paystack receives a generated guest email address for transaction requirements.

### 10.2 `paystack-webhook`

Responsibilities:

- Verify the Paystack HMAC-SHA512 signature
- Ignore non-success payment events
- Compare the webhook amount with the order amount
- Mark amount mismatches as failed
- Issue the voucher through the idempotent database function

It is configured to accept unauthenticated Paystack POST requests because Paystack does not send Supabase JWT authentication.

### 10.3 `order-status`

Responsibilities:

- Read an order only through the provided reference
- Return paid, pending, failed or sold-out status
- Verify pending transactions directly with Paystack if the webhook is delayed
- Return the voucher code only after successful issuance

## 11. Security and privacy

- The Supabase anonymous key is browser-visible and intended for limited public access.
- The service-role key is kept in the Edge Function environment, not in browser code.
- The public page does not collect customer names, email addresses or phone numbers during online purchase.
- Payment card and bank details are entered on Paystack.
- Orders are not publicly readable through normal browser RLS access; customers retrieve status by reference through an Edge Function.
- Pricing and public live availability are read-only public resources.
- Walk-in claim and admin/desk operations require authenticated Supabase access.
- Webhook requests are verified using a Paystack signature.
- The database issues codes idempotently, preventing repeat webhooks from generating duplicate vouchers.

The privacy policy states that Las Noches does not sell personal information or use it for advertising, and that collected records may be used for payment processing, operations, legal accounting and fraud prevention.

## 12. Customer support and policies

### Refunds

Refunds may be considered when:

- Payment succeeded but no code was shown or delivered
- The purchased voucher length sold out after payment
- The code does not work and cannot be replaced
- The customer was charged more than once

Refunds are generally not offered for used or partially used vouchers, lost codes or time lost because the customer did not use the code.

Requests should include:

- Order reference beginning with `ln_`
- Duration
- Amount
- Payment time
- Paystack receipt or bank alert if available

### Terms of use

Key rules include:

- Follow staff instructions
- Use only allocated seats or the Couch
- Vacate seats promptly
- Do not tamper with devices or systems
- No smoking, drugs, alcohol, weapons or disruptive behaviour
- No cheating or unfair play
- Damage may result in penalties
- Overtime attracts additional charges
- Internet and power may be affected by third-party outages

## 13. Data and integrations

### External integrations

- **Supabase:** data, authentication, realtime and Edge Functions
- **Paystack:** online payment collection
- **WhatsApp:** enquiries and support
- **Google Maps:** directions
- **Google Fonts:** font delivery
- **CDN libraries:** Supabase SDK, XLSX, jsPDF and jsPDF AutoTable

### WhatsApp

WhatsApp is used for:

- Weekly/monthly plan enquiries
- General workspace enquiries
- Payment and voucher problems
- Refund and account support

## 14. Current implementation observations

These points should be reviewed before presenting the site as fully complete:

1. The Paystack callback in `create-payment` is configured to `/home.html`, but no `home.html` file exists in the current workspace. The public page also knows how to accept `reference` or `trxref` from the URL, so the callback should normally return to the public page or a dedicated existing success page.
2. The manifest and service worker reference `icon-192.png` and `icon-512.png`, but those files do not appear in the current workspace listing.
3. The public page uses a fallback-pricing list and may automatically replace it with database prices.
4. The public page and refund policy describe internet differently: the website terms describe internet as an optional/included add-on, while the refund page title and refund explanations refer broadly to “Wi-Fi vouchers.”
5. The public page says stock is sold out by realtime voucher status, while the server performs an authoritative stock check during payment creation.
6. The front desk allows Couch as an assigned location, but the public seat grid only represents seats 1–15.
7. The admin export feature depends on external XLSX and jsPDF CDN libraries, so exports may fail offline or if those CDNs are blocked.
8. The app shell service worker excludes Supabase calls from cache, but cache behaviour for the rest of the shell should be retested after deployment updates.

## 15. Operational workflow summary

### Customer workflow

- Browse workspace information
- Check live availability
- Enquire about subscriptions
- Purchase timed workspace access
- Complete Paystack payment
- Receive and save voucher code
- Visit Las Noches and present/use the code

### Front-desk workflow

- Sign in with staff PIN
- Start or reopen a shift
- Monitor seats and upcoming expiries
- Select a free seat
- Choose or type a voucher
- Record duration, time and amount
- Assign online customers to a seat or Couch
- Monitor the live log

### Management workflow

- Sign in to the admin portal
- Review today's and lifetime performance
- Choose a report period
- Inspect customers, revenue and popular durations
- Export raw or summary reports

## 16. Recommended description for sharing

Las Noches is a modern co-working and gaming space in Minna that combines physical workspace access with an integrated digital booking and operations system. Customers can view live seat availability, purchase timed workspace access online, complete payment through Paystack and receive a voucher code. Staff can use a dedicated front-desk system to manage vouchers, seats, check-ins and expiry alerts, while management uses an admin dashboard for reporting and exports.

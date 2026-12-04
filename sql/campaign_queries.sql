-- =====================================================================
-- Airline Growth and Retention Analytics: analysis queries (MySQL)
-- Tables: nla_loyalty (monthly rows per member), ba_bookings (one row per booking attempt)
-- Results below were cross-checked against the Power BI dashboards.
-- =====================================================================


-- =====================================================================
-- PART 0: SETUP AND CHECKS
-- =====================================================================

-- Setup: one row per member.
-- nla_loyalty has several monthly rows per Loyalty Number and CLV repeats on every row,
-- so summing or averaging it directly overstates CLV. This view collapses to one row per member.
-- Flights and points are summed across a member's months.
CREATE OR REPLACE VIEW member_profile AS
SELECT
    `Loyalty Number`                AS loyalty_number,
    MAX(`Loyalty Card`)             AS tier,
    MAX(Province)                   AS region,
    MAX(Gender)                     AS gender,
    MAX(Education)                  AS education,
    MAX(Salary)                     AS salary,
    MAX(CLV)                        AS clv,
    MAX(tenure_months)              AS tenure_months,
    MAX(churned)                    AS churned,
    SUM(`Total Flights`)            AS total_flights,
    SUM(`Points Accumulated`)       AS points_accumulated,
    SUM(`Points Redeemed`)          AS points_redeemed
FROM nla_loyalty
GROUP BY `Loyalty Number`;

-- Check 1: members, churned members and average CLV
-- Expected: 16,737 members, 2,067 churned (12.35%), average CLV about 7,989
SELECT
    COUNT(*)                          AS members,
    SUM(churned)                      AS churned_members,
    ROUND(100.0 * SUM(churned) / COUNT(*), 2) AS churn_rate_pct,
    ROUND(AVG(clv), 0)                AS avg_clv
FROM member_profile;

-- Check 2: members whose churned flag changes across months
-- Expected: 0. If not 0, the churned flag is not constant per member.
SELECT COUNT(*) AS members_with_changing_churn_flag
FROM (
    SELECT `Loyalty Number`
    FROM nla_loyalty
    GROUP BY `Loyalty Number`
    HAVING COUNT(DISTINCT churned) > 1
) AS t;


-- =====================================================================
-- PART 1: RETENTION (nla_loyalty, one row per member via member_profile)
-- =====================================================================

-- Q1: Which loyalty tiers, regions and demographic segments have the highest average and total CLV?
-- Segments with fewer than 30 members are excluded so tiny groups do not top the list.
SELECT
    tier,
    region,
    gender,
    education,
    ROUND(AVG(clv), 2)  AS avg_clv,
    ROUND(SUM(clv), 2)  AS total_clv,
    COUNT(*)            AS num_members
FROM member_profile
GROUP BY tier, region, gender, education
HAVING COUNT(*) >= 30
ORDER BY avg_clv DESC
LIMIT 20;


-- Q2: How do churn, tenure and average CLV vary across loyalty tiers and regions?
SELECT
    tier,
    region,
    churned,
    COUNT(*)                        AS num_members,
    ROUND(AVG(tenure_months), 1)    AS avg_tenure_months,
    ROUND(AVG(clv), 2)              AS avg_clv,
    ROUND(AVG(salary), 2)           AS avg_salary
FROM member_profile
GROUP BY tier, region, churned
ORDER BY churned DESC, num_members DESC;


-- Q5: How do CLV, flight activity and points compare across loyalty tiers?
-- Flights and points are per member (summed across months).
-- Expected (approx.): average flights per member 30.6 / 30.5 / 30.3 for Aurora / Nova / Star
SELECT
    tier,
    ROUND(AVG(clv), 2)                          AS avg_clv,
    ROUND(AVG(total_flights), 2)                AS avg_flights_per_member,
    ROUND(AVG(points_accumulated) / 1000, 1)    AS avg_points_per_member_000s,
    ROUND(SUM(points_accumulated), 0)           AS total_points_earned,
    ROUND(SUM(points_redeemed), 0)              AS total_points_redeemed,
    ROUND(100.0 * SUM(points_redeemed) / NULLIF(SUM(points_accumulated), 0), 2) AS redemption_rate_pct,
    COUNT(*)                                    AS num_members
FROM member_profile
GROUP BY tier
ORDER BY avg_clv DESC;


-- Q6: Which high-value segments (tier, region, education) churn the most?
-- High value = CLV of 8,940.58 or more (top quartile of CLV, the same cutoff as the Power BI dashboard).
-- Segments with fewer than 20 high-value members are excluded.
SELECT
    tier,
    region,
    education,
    ROUND(AVG(clv), 2)                          AS avg_clv,
    ROUND(AVG(tenure_months), 1)                AS avg_tenure_months,
    SUM(churned)                                AS churned_members,
    COUNT(*)                                    AS high_value_members,
    ROUND(100.0 * SUM(churned) / COUNT(*), 2)   AS churn_rate_pct
FROM member_profile
WHERE clv >= 8940.58
GROUP BY tier, region, education
HAVING COUNT(*) >= 20
ORDER BY churn_rate_pct DESC, churned_members DESC
LIMIT 15;


-- Q6b: High-value churned members by region (counts and rate)
-- Expected: 519 high-value churned members of 4,185 (12.4%), Ontario 170, British Columbia 129, Quebec 116
SELECT
    region,
    COUNT(*)                                    AS high_value_members,
    SUM(churned)                                AS high_value_churned,
    ROUND(100.0 * SUM(churned) / COUNT(*), 2)   AS churn_rate_pct
FROM member_profile
WHERE clv >= 8940.58
GROUP BY region
ORDER BY high_value_churned DESC;


-- =====================================================================
-- PART 2: BOOKINGS AND CAMPAIGNS (ba_bookings, one row per booking attempt)
-- =====================================================================

-- Q3: Which routes, sales channels and trip types convert best?
-- Groups with fewer than 100 attempts are excluded so low-volume groups do not show 100% conversion.
SELECT
    route,
    sales_channel,
    trip_type,
    COUNT(*)                                            AS total_attempts,
    SUM(booking_complete)                               AS completed_bookings,
    ROUND(100.0 * SUM(booking_complete) / COUNT(*), 2)  AS conversion_rate_pct
FROM ba_bookings
GROUP BY route, sales_channel, trip_type
HAVING COUNT(*) >= 100
ORDER BY conversion_rate_pct DESC, total_attempts DESC
LIMIT 20;


-- Q3b: Conversion by sales channel
-- Expected: internet 15.5%, mobile 10.8%, overall 14.96% (7,478 of 50,000)
SELECT
    sales_channel,
    COUNT(*)                                            AS total_attempts,
    SUM(booking_complete)                               AS completed_bookings,
    ROUND(100.0 * SUM(booking_complete) / COUNT(*), 2)  AS conversion_rate_pct
FROM ba_bookings
GROUP BY sales_channel
ORDER BY conversion_rate_pct DESC;


-- Q4: Which marketing channels have the lowest true CAC and the highest ROAS?
-- CAC = total spend / completed bookings. ROAS = total ancillary revenue / total spend (sums, not row averages).
-- Direct and Organic have no spend, so CAC and ROAS are NULL, not zero.
-- Expected: Email CRM 76.56 / 2.98, Meta Ads 257.06 / 0.94, Paid Search 298.92 / 0.79
SELECT
    campaign_channel,
    COUNT(*)                                            AS total_bookings_attempted,
    SUM(booking_complete)                               AS conversions,
    ROUND(100.0 * SUM(booking_complete) / COUNT(*), 2)  AS conversion_rate_pct,
    ROUND(SUM(campaign_spend_per_booking), 2)           AS total_spend,
    CASE
        WHEN SUM(campaign_spend_per_booking) = 0 THEN NULL
        ELSE ROUND(SUM(campaign_spend_per_booking) / NULLIF(SUM(booking_complete), 0), 2)
    END                                                 AS true_cac,
    CASE
        WHEN SUM(campaign_spend_per_booking) = 0 THEN NULL
        ELSE ROUND(SUM(total_ancillary_rev) / SUM(campaign_spend_per_booking), 2)
    END                                                 AS roas,
    ROUND(SUM(total_ancillary_rev), 2)                  AS total_ancillary_revenue
FROM ba_bookings
GROUP BY campaign_channel
ORDER BY true_cac IS NULL, true_cac;



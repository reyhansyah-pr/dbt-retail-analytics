-- {#
--     Daily revenue monitoring.

--     Each day's recognised net revenue is compared with the same weekday over
--     the previous N weeks (FMCG ordering is strongly weekly: Mondays and
--     Saturdays look nothing alike). A day is flagged when it sits more than
--     `anomaly_z_threshold` robust standard deviations from that baseline.

--     The baseline uses the median and the median absolute deviation (MAD)
--     rather than the mean and standard deviation. With a plain mean/stddev, one
--     spike inflates the baseline so much that a dead day the following week no
--     longer looks unusual. Median/MAD ignores single outliers, so both get caught.

--     Days with no orders are kept as zero revenue (via the calendar), because a
--     silent day is often the anomaly worth catching: a broken feed, not a quiet
--     market.
-- #}

{% set baseline_weeks = var('anomaly_baseline_weeks') %}
{% set min_history = var('anomaly_min_history_weeks') %}
{% set threshold = var('anomaly_z_threshold') %}

with calendar as (

    select date_day, iso_day_of_week
    from {{ ref('dim_date') }}

),

daily as (

    select
        order_date                                                  as date_day,
        sum(case when is_recognised_revenue then net_revenue else 0 end) as net_revenue,
        count(distinct case when is_recognised_revenue then order_id end) as order_count
    from {{ ref('fct_order_lines') }}
    group by 1

),

filled as (

    select
        calendar.date_day,
        calendar.iso_day_of_week,
        cast(coalesce(daily.net_revenue, 0) as double) as net_revenue,
        coalesce(daily.order_count, 0)  as order_count
    from calendar
    left join daily
        on calendar.date_day = daily.date_day
    -- Only monitor the period the data covers.
    where calendar.date_day between (select min(date_day) from daily)
                                and (select max(date_day) from daily)

),

baseline as (

    select
        *,
        median(net_revenue) over same_weekday_history      as baseline_net_revenue,
        -- 1.4826 * MAD estimates the standard deviation for normal data.
        1.4826 * mad(net_revenue) over same_weekday_history as baseline_spread,
        count(*) over same_weekday_history                 as baseline_weeks
    from filled
    window same_weekday_history as (
        partition by iso_day_of_week
        order by date_day
        rows between {{ baseline_weeks }} preceding and 1 preceding
    )

),

scored as (

    select
        *,
        case
            when baseline_weeks >= {{ min_history }} and baseline_spread > 0
                then (net_revenue - baseline_net_revenue) / baseline_spread
        end as z_score
    from baseline

)

select
    date_day,
    iso_day_of_week,
    net_revenue,
    order_count,
    baseline_net_revenue,
    baseline_spread,
    baseline_weeks,
    z_score,
    coalesce(abs(z_score) >= {{ threshold }}, false)   as is_anomaly,
    case
        when z_score >= {{ threshold }} then 'spike'
        when z_score <= -{{ threshold }} then 'drop'
    end                                                 as anomaly_direction
from scored

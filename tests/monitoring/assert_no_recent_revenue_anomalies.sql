{{ config(severity = 'warn', tags = ['monitoring']) }}

{#
    Monitoring check: warns (doesn't fail the build) when any day in the last
    `anomaly_monitor_days` days of data is a revenue anomaly. In production this
    runs after each load, and the warning goes to the data team's alert channel.
#}

select
    date_day,
    net_revenue,
    baseline_net_revenue,
    z_score,
    anomaly_direction
from {{ ref('fct_daily_revenue_anomalies') }}
where is_anomaly
  and date_day > (
      select max(date_day) - interval '{{ var("anomaly_monitor_days") }} days'
      from {{ ref('fct_daily_revenue_anomalies') }}
  )

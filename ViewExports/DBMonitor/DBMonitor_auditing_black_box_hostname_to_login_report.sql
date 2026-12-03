



CREATE View auditing.black_box_hostname_to_login_report
as

select 
LoginName
,HOSTNAME
,Max(StartTime) as LastRequestTime
,COUNT(*) TotalRequests
	from  auditing.black_box_details  with(nolock)
		group by 
		LoginName	
		,HOSTNAME



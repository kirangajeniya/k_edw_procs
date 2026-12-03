
CREATE  VIEW [dbo].[SailPoint] AS

select distinct
u.UserID,
replace(u.NTNAME,'AWACGBL\','') NTNAME,
u.UserName,
concat(case when uv.Segment = '' then 'Segment: ALL' else 'Segment: ' + 
replace(replace(replace(uv.Segment ,'Reinsurance','AWRe'),'Global Markets Insurance','GMI'),'North American Insurance','NAI')
end , ' |',
CASE WHEN ExcludeRegion ='Asia,Bermuda,Europe,Not Coded' THEN ' Expenses: US'
 WHEN ExcludeRegion ='Asia,Bermuda,Europe,Not Coded,US' THEN ' Expenses: No Access'
 WHEN ExcludeRegion ='Asia,Bermuda,Not Coded' THEN ' Expenses: Europe + US'
 WHEN ExcludeRegion ='Asia,Bermuda,Not Coded,US' THEN ' Expenses: Europe'
 WHEN ExcludeRegion ='Asia,Europe,Not Coded' THEN ' Expenses: Bermuda + US'
 WHEN ExcludeRegion ='Asia,Europe,Not Coded,US' THEN ' Expenses: Bermuda'
 WHEN ExcludeRegion ='Bermuda,Europe,Not Coded,US' THEN ' Expenses: Asia'
 WHEN ExcludeRegion ='Bermuda,Not Coded,US' THEN ' Expenses: Asia + Europe'
 WHEN ExcludeRegion ='Not Coded,US' THEN ' Expenses: Asia + Europe + Bermuda'
 WHEN ExcludeRegion ='US,Asia,Bermuda,Europe,Not Coded' THEN ' Expenses: No Access'
  WHEN ExcludeRegion ='' THEN ' Expenses: ALL'
else 'Expenses: Access to Regions Excluding: ' + ExcludeRegion
end
) as Entitlements,
case
when uv.Segment = '' then
'* No Segment Restrictions'
else 'Segment Access: ' + uv.Segment end + ' | ' +
CASE WHEN ExcludeRegion ='Asia,Bermuda,Europe,Not Coded' THEN 'Expenses: Access to US Expenses'
 WHEN ExcludeRegion ='Asia,Bermuda,Europe,Not Coded,US' THEN 'Expenses: No Access'
 WHEN ExcludeRegion ='Asia,Bermuda,Not Coded' THEN 'Expenses: Access to Europe & US Expenses'
 WHEN ExcludeRegion ='Asia,Bermuda,Not Coded,US' THEN 'Expenses: Access to Europe Expenses'
 WHEN ExcludeRegion ='Asia,Europe,Not Coded' THEN 'Expenses: Access to Bermuda & US Expenses'
 WHEN ExcludeRegion ='Asia,Europe,Not Coded,US' THEN 'Expenses: Access to Bermuda Expenses'
 WHEN ExcludeRegion ='Bermuda,Europe,Not Coded,US' THEN 'Expenses: Access to Asia Expenses'
 WHEN ExcludeRegion ='Bermuda,Not Coded,US' THEN 'Expenses: Access to Asia and Europe Expenses'
 WHEN ExcludeRegion ='Not Coded,US' THEN 'Expenses: Access to Asia, Europe & Bermuda Expenses'
 WHEN ExcludeRegion ='US,Asia,Bermuda,Europe,Not Coded' THEN 'Expenses: No Access'
  WHEN ExcludeRegion ='' THEN 'Expenses: * Access to ALL Expenses'
else 'Expenses: Access to Regions Excluding: ' + ExcludeRegion
end Description
 FROM [Dashboard].[dbo].[UserRestrictions] urr
 inner join Dashboard.admin.UserSecurity u on u.UserID = urr.UserID
 inner join  dbo.UserViews uv on uv.UserID = urr.UserID
 where 1=1
 and u.Active = 1
 and u.NTNAME not in ('AWACGBL\srv-qlikview','AWACGBL\srv-qlikview-uat','AWACGBL\srv-qvnprint','AWACGBL\srv-qlikview-dev')
;

 



CREATE  VIEW [dbo].[vw_InForcePolicies] AS

/************************************************************************************************************
 ** Name:	dbo.vw_InForcePolicies
 **
 ** Desc:	View created for Client Engagement (Marketing Dept) to be used as Power BI data source.
 **         Sources in-force policy data from Performance Dashboard staging data (all segments)
 **         for dynamic in-force period of prior 3 years plus this year to date.
 **         Filter logic in place as defined by Marketing to eliminate outlier noise.
 **
 ** Tables: Dashboard.dbo.StagePolicy
 **         Dashboard.dbo.StageDimension
 **         Dashboard.map.BusinessGroup 
 **
 **         Date:         Author:         Description:
 **         ----------    ------------    -------------------------------------------------------------------
 **         2023-03-22    Brent Dej       Initial Version
 ************************************************************************************************************/


SELECT CONVERT(VARCHAR(10),DATEADD(YEAR, DATEDIFF(YEAR, 0, DATEADD(YEAR,-3,GETDATE())), 0), 23) AS startingDate
      ,EOMONTH(GETDATE()) AS endingDate
      ,p.[Assured]
      ,p.[AssuredCity]
      ,p.[AssuredState]
      ,p.[State] AS [Risk Location State]
      ,p.[AssuredCountry]
      ,p.[InceptionDate]
      ,p.[ExpiryDate]
      ,p.[BrokerGroup]
      ,p.[Broker]
      ,p.[BrokerCity]
      ,p.[BrokerRegion]
      ,p.[BrokerState]
      ,d.Office
      ,COALESCE(bg1.BusinessGroup, bg2.BusinessGroup, bg3.BusinessGroup, bg4.BusinessGroup,'Not Coded') AS BusinessGroup
      ,d.LineOfBusiness AS BusinessUnit
      ,p.[Underwriter]
      ,p.[Industry]
      ,SUM(p.[PremiumByPolicy]) AS GWP
FROM dbo.StagePolicy p
   INNER JOIN dbo.StageDimension d
   ON p.DimensionID = d.DimensionID

   LEFT OUTER JOIN Dashboard.map.BusinessGroup bg1  
   ON  d.Segment = bg1.Segment
   AND d.LineOfBusiness = bg1.LineOfBusiness
   AND d.Office = bg1.Office
   AND d.BusinessType = bg1.BusinessType
   AND bg1.Active = 1

   LEFT OUTER JOIN Dashboard.map.BusinessGroup bg2
   ON  d.Segment = bg2.Segment
   AND d.LineOfBusiness = bg2.LineOfBusiness
   AND 'Not Coded' = bg2.Office
   AND d.BusinessType = bg2.BusinessType
   AND bg2.Active = 1

   LEFT OUTER JOIN Dashboard.map.BusinessGroup bg3
   ON  d.Segment = bg3.Segment
   AND d.LineOfBusiness = bg3.LineOfBusiness
   AND d.Office = bg3.Office
   AND 'Not Coded' = bg3.BusinessType
   AND bg3.Active = 1
   
   LEFT OUTER JOIN Dashboard.map.BusinessGroup bg4
   ON  d.Segment = bg4.Segment
   AND d.LineOfBusiness = bg4.LineOfBusiness
   AND 'Not Coded' = bg4.Office
   AND 'Not Coded' = bg4.BusinessType
   AND bg4.Active = 1

WHERE d.Segment <> 'Reinsurance'
-- inForce policies,  reporting period is past three years plus current end of month
AND p.InceptionDate <= EOMONTH(GETDATE())
AND p.ExpiryDate >= DATEADD(YEAR, DATEDIFF(YEAR, 0, DATEADD(YEAR,-3,GETDATE())), 0)
AND COALESCE(bg1.BusinessGroup, bg2.BusinessGroup, bg3.BusinessGroup, bg4.BusinessGroup,'Not Coded') 
                        NOT IN ('Arya Claims Services', 'Aviation', 'M&A', 'Runoff', 'Vault')
AND d.LineOfBusiness    NOT IN ('Package - Commercial','Package - Personal Lines','Programs','Pet','VOBA','Workers Compensation','Workers Comp - Construction','Motor')
AND p.SubLineOfBusiness NOT IN ('E&O Lawyers','E&O Lawyers - Assure')


GROUP BY p.[Assured]
        ,p.[AssuredCity]
        ,p.[AssuredState]
        ,p.[State]
        ,p.[AssuredCountry]
        ,p.[InceptionDate]
        ,p.[ExpiryDate]
        ,p.[BrokerGroup]
        ,p.[Broker]
        ,p.[BrokerCity]
        ,p.[BrokerRegion]
        ,p.[BrokerState]
        ,d.Office
        ,COALESCE(bg1.BusinessGroup, bg2.BusinessGroup, bg3.BusinessGroup, bg4.BusinessGroup,'Not Coded')
        ,d.LineOfBusiness
        ,p.[Underwriter]
        ,p.[Industry];




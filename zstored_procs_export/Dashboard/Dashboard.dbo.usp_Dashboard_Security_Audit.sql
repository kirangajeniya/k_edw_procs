-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Security_Audit


CREATE PROCEDURE dbo.usp_Dashboard_Security_Audit (@StartDate DATETIME = NULL, @EndDate DATETIME = NULL)
AS 

	/*******************************************************************************
	**     Name:    usp_Dashboard_Security_Audit
	**     Desc:    Query Performance Dashboard security tables for modifications
	**     Parms:   Start Date, End Date
	**
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     05/22/2018    Brent Dej            Initial Version
        **
	*******************************************************************************/


   IF @StartDate IS NULL OR @EndDate IS NULL
      BEGIN
         PRINT 'usp_Dashboard_Security_Audit -- Report Period Missing'
         RETURN
      END

   IF @StartDate > @EndDate 
      BEGIN
         PRINT 'usp_Dashboard_Security_Audit -- Invalid Report Period'
         RETURN
      END


SELECT u.UserName,
       u.NTName,
       CASE u.Active WHEN 1 THEN 'Active User' ELSE 'Deleted User' END AS [User Status],
       CASE WHEN u.insert_datetime   IS NOT NULL THEN 'User Add: '      + CONVERT(varchar, u.insert_datetime, 102)    ELSE '' END AS 'Add',
       CASE WHEN u.modified_datetime IS NOT NULL THEN 'User Modified: ' + CONVERT(varchar, u.modified_datetime, 102)  ELSE '' END AS 'Chg', 
       CASE WHEN u.delete_datetime   IS NOT NULL THEN 'User Removed: '  + CONVERT(varchar, u.delete_datetime, 102)    ELSE '' END AS 'Del',
       --
       ISNULL(s.UserSegment,'') as Segment,          
       CASE WHEN s.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, s.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN s.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, s.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN s.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, s.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(r.UserRegion,'') as Region,            	  
       CASE WHEN r.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, r.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN r.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, r.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN r.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, r.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(l.UserLineOfBusiness,'') as LOB,       	  
       CASE WHEN l.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, l.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN l.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, l.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN l.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, l.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(o.UserOffice,'') as Office,           	   
       CASE WHEN o.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, o.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN o.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, o.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN o.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, o.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(b.UserBusinessType,'') as [Business Type], 	   
       CASE WHEN b.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, b.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN b.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, b.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN b.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, b.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       --
       ISNULL(rs.RestrictSegment,'') as [Restrict Segment],          
       CASE WHEN rs.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, rs.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN rs.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, rs.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN rs.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, rs.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(rr.ExcludeRegion,'') as [Exclude Region],            	  
       CASE WHEN rr.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, rr.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN rr.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, rr.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN rr.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, rr.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(rl.restrictLineOfBusiness,'') as [Restrict LOB],       	  
       CASE WHEN rl.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, rl.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN rl.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, rl.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN rl.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, rl.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(ro.restrictOffice,'') as [Restrict Office],           	   
       CASE WHEN ro.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, ro.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN ro.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, ro.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN ro.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, ro.delete_datetime, 102)   ELSE '' END AS 'Del',
       --
       ISNULL(rb.RestrictBusinessType,'') as [Restrict Business Type], 	   
       CASE WHEN rb.insert_datetime   IS NOT NULL THEN 'Add: '      + CONVERT(varchar, rb.insert_datetime, 102)   ELSE '' END AS 'Add',
       CASE WHEN rb.modified_datetime IS NOT NULL THEN 'Modified: ' + CONVERT(varchar, rb.modified_datetime, 102) ELSE '' END AS 'Chg',
       CASE WHEN rb.delete_datetime   IS NOT NULL THEN 'Removed: '  + CONVERT(varchar, rb.delete_datetime, 102)   ELSE '' END AS 'Del'
FROM
	Dashboard.admin.UserSecurity u
LEFT JOIN
	Dashboard.admin.UserSegment s
		ON u.UserID = s.UserID  
		   AND (s.insert_datetime BETWEEN @StartDate AND @EndDate OR s.modified_datetime BETWEEN @StartDate AND @EndDate OR s.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.UserRegion r
		ON u.UserID = r.UserID 
           AND (r.insert_datetime BETWEEN @StartDate AND @EndDate OR r.modified_datetime BETWEEN @StartDate AND @EndDate OR r.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.UserLineOfBusiness l
		ON u.UserID = l.UserID 
           AND (l.insert_datetime BETWEEN @StartDate AND @EndDate OR l.modified_datetime BETWEEN @StartDate AND @EndDate OR l.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.UserOffice o
		on u.UserID = o.UserID
           AND (o.insert_datetime BETWEEN @StartDate AND @EndDate OR o.modified_datetime BETWEEN @StartDate AND @EndDate OR o.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.UserBusinessType b
		on u.UserID = b.UserID 
           AND (b.insert_datetime BETWEEN @StartDate AND @EndDate OR b.modified_datetime BETWEEN @StartDate AND @EndDate OR b.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.RestrictSegment rs
		ON u.UserID = rs.UserID  
		   AND (rs.insert_datetime BETWEEN @StartDate AND @EndDate OR rs.modified_datetime BETWEEN @StartDate AND @EndDate OR rs.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.RestrictRegion rr
		ON u.UserID = rr.UserID 
           AND (rr.insert_datetime BETWEEN @StartDate AND @EndDate OR rr.modified_datetime BETWEEN @StartDate AND @EndDate OR rr.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.RestrictLineOfBusiness rl
		ON u.UserID = rl.UserID 
           AND (rl.insert_datetime BETWEEN @StartDate AND @EndDate OR rl.modified_datetime BETWEEN @StartDate AND @EndDate OR rl.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.RestrictOffice ro
		on u.UserID = ro.UserID
           AND (ro.insert_datetime BETWEEN @StartDate AND @EndDate OR ro.modified_datetime BETWEEN @StartDate AND @EndDate OR ro.delete_datetime BETWEEN @StartDate AND @EndDate)
LEFT JOIN
	Dashboard.admin.RestrictBusinessType rb
		on u.UserID = rb.UserID 
           AND (rb.insert_datetime BETWEEN @StartDate AND @EndDate OR rb.modified_datetime BETWEEN @StartDate AND @EndDate OR rb.delete_datetime BETWEEN @StartDate AND @EndDate)
WHERE COALESCE(s.UserSegment, r.UserRegion, l.UserLineOfBusiness, o.UserOffice, b.UserBusinessType, rs.RestrictSegment, rr.ExcludeRegion, rl.RestrictLineOfBusiness, ro.RestrictOffice, rb.RestrictBusinessType) IS NOT NULL
    OR u.insert_datetime   BETWEEN @StartDate AND @EndDate 
    OR u.modified_datetime BETWEEN @StartDate AND @EndDate
    OR u.delete_datetime   BETWEEN @StartDate AND @EndDate
ORDER BY u.UserName

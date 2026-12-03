
CREATE VIEW dbo.UserRestrictions AS

SELECT
	u.UserID,
	NTName,
	UserName,
	ISNULL(RestrictSegment,'') as Segment,
	ISNULL(ExcludeRegion,'') as ExcludeRegion,
	ISNULL(RestrictLineOfBusiness,'') as LOB,
	ISNULL(RestrictOffice,'') as Office,
	ISNULL(RestrictBusinessType,'') as BusinessType	
FROM
	admin.UserSecurity u
LEFT JOIN
	admin.RestrictSegment s
		ON u.UserID = s.UserID AND s.Active = 1
LEFT JOIN
	admin.RestrictRegion r
		ON u.UserID = r.UserID AND r.Active = 1
LEFT JOIN
	admin.RestrictLineOfBusiness l
		ON u.UserID = l.UserID AND l.Active = 1
LEFT JOIN
	admin.RestrictOffice o
		on u.UserID = o.UserId AND o.Active = 1
LEFT JOIN
	admin.RestrictBusinessType b
		on u.UserID = b.UserID AND b.Active = 1
WHERE u.Active = 1



CREATE VIEW dbo.UserViews AS

SELECT
	u.UserID,
	NTName,
	UserName,
	ISNULL(UserSegment,'') as Segment,
	ISNULL(UserRegion,'') as Region,
	ISNULL(UserLineOfBusiness,'') as LOB,
	ISNULL(UserOffice,'') as Office,
	ISNULL(UserBusinessType,'') as BusinessType
FROM
	admin.UserSecurity u
LEFT JOIN
	admin.UserSegment s
		ON u.UserID = s.UserID AND s.Active = 1
LEFT JOIN
	admin.UserRegion r
		ON u.UserID = r.UserID AND r.Active = 1
LEFT JOIN
	admin.UserLineOfBusiness l
		ON u.UserID = l.UserID AND l.Active = 1
LEFT JOIN
	admin.UserOffice o
		on u.UserID = o.UserID AND o.Active = 1
LEFT JOIN
	admin.UserBusinessType b
		on u.UserID = b.UserID AND b.Active = 1
WHERE u.Active = 1


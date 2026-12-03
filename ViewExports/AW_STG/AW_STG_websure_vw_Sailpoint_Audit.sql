
CREATE VIEW [Websure].[vw_Sailpoint_Audit] AS
SELECT AD
		,WebsureID
		,EmailAddress
		,FullName
		,JobTitle
		,UserGroup
		,RoleName
		,Commission
		,CAR_Limit
		,PO_SI_Limit
		,CC_SI_Limit
		,Premium_Limit
		,Corporate_Clearance_Limit
		,Healthcare_Limit
		,PI_Limit
		,Payment_Reserve_Authority
FROM [Websure].[Sailpoint_Audit]


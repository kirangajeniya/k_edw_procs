
CREATE VIEW [dbo].[VW_MDM_BROKER_CONTACT_GROUP]
AS 
SELECT Name ContactName, 
	[Group] AS ContactGroup ,
	contactEmail COLLATE Latin1_General_CI_AI AS ContactEmail
FROM mds.mdm.Broker_Contact_Group 
WHERE validationstatus='Validation Succeeded'


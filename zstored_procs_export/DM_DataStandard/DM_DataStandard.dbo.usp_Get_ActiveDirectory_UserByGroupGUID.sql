-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ActiveDirectory_UserByGroupGUID


CREATE PROCEDURE [dbo].[usp_Get_ActiveDirectory_UserByGroupGUID] (@GUID uniqueidentifier = NULL)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	
	SELECT
		usr.KalidoID,
		usr.GUID,
		src.System,
		usr.AdPath,
		usr.Location,
		usr.EmployeeID,
		usr.DisplayName,
		usr.Surname,
		usr.GivenName,
		usr.Title,
		usr.PersonalTitle,
		usr.Department,
		usr.Company,
		usr.Office,
		usr.Email,
		usr.PhoneNumber,
		usr.MobileNumber,
		usr.InternalNumber,
		usr.FaxNumber,
		usr.JobTitle,
		usr.JobTitleAbbreviated,
		usr.CostCenter,
		usr.AccountDisabled,
		usr.Deleted,
		src.System
	FROM
		dbo.ActiveDirectoryCrossRef xref
			INNER JOIN dbo.ActiveDirectoryUser usr
				ON usr.UserID = xref.UserID
			INNER JOIN dbo.ActiveDirectoryGroup grp
				ON grp.GroupID = xref.GroupID
			LEFT JOIN dbo.Source src
				ON usr.SourceID = src.SourceID
	WHERE UPPER(grp.GUID) = UPPER(@GUID)
END



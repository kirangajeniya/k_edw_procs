-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ActiveDirectory_UserByGUID


CREATE PROCEDURE dbo.usp_Get_ActiveDirectory_UserByGUID (@GUID uniqueidentifier = NULL)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	SELECT
			usr.KalidoID,
			usr.GUID,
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
			dbo.ActiveDirectoryUser usr
				LEFT JOIN dbo.Source src
					ON usr.SourceID = src.SourceID
		WHERE UPPER(usr.GUID) = UPPER(@GUID)
	
END

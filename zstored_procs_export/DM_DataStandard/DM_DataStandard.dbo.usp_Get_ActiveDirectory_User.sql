-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ActiveDirectory_User


CREATE PROCEDURE dbo.usp_Get_ActiveDirectory_User (@UserName VARCHAR(250) = NULL)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	
	IF (@UserName IS NULL)
	BEGIN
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
	END
	ELSE BEGIN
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
		WHERE UPPER(usr.KalidoID) = UPPER(@UserName)
	END
END

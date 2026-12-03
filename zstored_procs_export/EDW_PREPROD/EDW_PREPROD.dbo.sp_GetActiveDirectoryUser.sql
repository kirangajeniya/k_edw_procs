-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_GetActiveDirectoryUser


-- =============================================
-- Author:        <Luan Huynh>
-- Create date: <04/23/2011>
-- Description:   <Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[sp_GetActiveDirectoryUser]
      -- Add the parameters for the stored procedure here
      @NetWorkID varchar(50) = null
AS
BEGIN
      -- SET NOCOUNT ON added to prevent extra result sets from
      -- interfering with SELECT statements.
      SET NOCOUNT ON;



IF (@NetWorkID is NULL)
begin
   SELECT  NetWorkID, GivenName as 'FirstName', SurName as 'LastName'
   ,Email as 'EmailAddress', Department, Location, Deleted
   
     from LOOKUP_AD_USERS WHERE Deleted = 0
END
else
begin
      SELECT  NetWorkID, GivenName as 'FirstName', SurName as 'LastName'
   ,Email as 'EmailAddress', Department, Location, Deleted
   
     from LOOKUP_AD_USERS WHERE NetworkID = @NetWorkID
     AND Deleted = 0
end 
end

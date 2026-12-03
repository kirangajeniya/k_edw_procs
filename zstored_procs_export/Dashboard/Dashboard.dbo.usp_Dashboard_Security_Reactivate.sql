-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Security_Reactivate


CREATE PROCEDURE dbo.usp_Dashboard_Security_Reactivate (@delUserName VARCHAR(250) = NULL)

AS 

/**********************************************************************************************************
 **   Name:    usp_Dashboard_Security_Reactivate
 **   Desc:    Reactivate an existing user
 **
 **   Date:         Author:         Description:
 **   ----------    ------------   -------------------------------------
 **   05/10/2023    Brent Dej      Initial Version
 **
 **
 **********************************************************************************************************/  
  
   -- Get rid of performance killing displays
   SET nocount ON


   IF @delUserName IS NULL
      BEGIN
         PRINT 'usp_Dashboard_Security_Reactivate -- Invalid user name passed as a parameter'
         RETURN
      END

BEGIN TRY

   PRINT 'usp_Dashboard_Security_Reactivate -- Reactivating Dashboard User: '+@delUserName


   -- get User ID for passed User Name
   DECLARE @delUserID INT
   SELECT @delUserID = UserID
      FROM admin.UserSecurity
      WHERE UserName = @delUserName AND Active = 0

   -- inactivate user and all associated security settings
   IF @delUserID IS NOT NULL
   BEGIN

      UPDATE admin.UserSegment
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserRegion
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserOffice
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserBusinessType
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserLineOfBusiness
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictSegment
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictRegion
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictOffice
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictBusinessType
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictLineOfBusiness
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserSecurity
         SET Active = 1, modified_datetime = getdate()
      WHERE UserID = @delUserID


      PRINT 'usp_Dashboard_Security_Reactivate -- Dashboard User Successfully Reactivated: '+@delUserName
   END
   ELSE
   BEGIN

      PRINT 'usp_Dashboard_Security_Reactivate -- Inactive Dashboard User Does Not Exist: '+@delUserName
   END 

   -- Done
   SET nocount OFF

 END TRY

 BEGIN CATCH
    PRINT 'usp_Dashboard_Security_Reactivate -- Reactivating Dashboard User Failed: '+@delUserName
 END CATCH


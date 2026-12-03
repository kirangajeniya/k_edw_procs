-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Security_Inactivate


CREATE PROCEDURE dbo.usp_Dashboard_Security_Inactivate (@delUserName VARCHAR(250) = NULL, @outputMsg VARCHAR(1000) OUTPUT)

AS 

/**********************************************************************************************************
 **   Name:    usp_Dashboard_Security_Inactivate
 **   Desc:    Disable existing Performance Dashboard user
 **
 **   Date:         Author:         Description:
 **   ----------    ------------   -------------------------------------
 **   03/15/2018    Brent Dej      Initial Version
 **   05/18/2023    Brent Dej      Add return value (0=Success) and message output 
 **
 **********************************************************************************************************/  
   
   -- Get rid of performance killing displays
   SET nocount ON


   IF @delUserName IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_Dashboard_Security_Inactivate -- Invalid user name passed as a parameter'
         RETURN 1
      END

   -- get User ID for passed User Name
   DECLARE @delUserID INT
   SELECT @delUserID = UserID
      FROM admin.UserSecurity
      WHERE UserName = @delUserName AND Active = 1

   -- validate passed user name
   IF @delUserID IS NULL
   BEGIN
         SELECT @outputMsg = 'usp_Dashboard_Security_Inactivate -- Selected Dashboard user does not exist: '+ @delUserName
         RETURN 1
   END

-- inactivate user and all associated security settings
BEGIN TRANSACTION

BEGIN TRY

   --PRINT 'usp_Dashboard_Security_Inactivate -- Inactivating Dashboard User: '+@delUserName

      UPDATE admin.UserSegment
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserRegion
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserOffice
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserBusinessType
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserLineOfBusiness
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictSegment
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictRegion
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictOffice
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictBusinessType
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.RestrictLineOfBusiness
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      UPDATE admin.UserSecurity
         SET Active = 0, delete_datetime = getdate()
      WHERE UserID = @delUserID

      -- Done
      SELECT @outputMsg =  'usp_Dashboard_Security_Inactivate -- Dashboard User Successfully Removed: '+@delUserName

      IF @@TRANCOUNT > 0  
         COMMIT TRANSACTION 

      RETURN 0
 END TRY


 BEGIN CATCH
    SELECT @outputMsg =  'usp_Dashboard_Security_Inactivate -- Removing Dashboard User Failed: '+@delUserName

    IF @@TRANCOUNT > 0  
        ROLLBACK TRANSACTION

    RETURN 1
 END CATCH

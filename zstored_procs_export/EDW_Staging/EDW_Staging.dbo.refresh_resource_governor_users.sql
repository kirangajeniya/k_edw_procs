-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: refresh_resource_governor_users





CREATE PROCEDURE [dbo].[refresh_resource_governor_users]
AS /*****************************************************************************
	**		Name:	[dbo].[refresh_resource_governor_users]
	**		Desc:	Refreshes resource_governor_users on master with members of Group-AWAC-Dep-CognosReportStudioUsers  
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		23/02/2016	Elaine Coyne	Initial Version
	**		
	**
	******************************************************************************/

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	

    BEGIN TRANSACTION; 
		
			-- Clear user table
    TRUNCATE TABLE master.dbo.resource_governor_Users;
			
			-- Insert records
    INSERT  INTO [master].[dbo].[resource_governor_Users]
            SELECT  DISTINCT 'AWACGBL\' + lkp.NetworkID ,
                    lkg.Name
            FROM    EDW_PREPROD.dbo.MAP_AD_USER_GROUP adg
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_AD_USERS lkp ON lkp.SID = adg.UserLogIn
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_AD_GROUPS lkg ON lkg.SID = adg.GroupLogIn
            WHERE   lkg.Name = 'Group-AWAC-Dep-CognosConsumers'
            ORDER BY 1 ,
                    2;

								-- insert any users not in Group-AWAC-Dep-CognosConsumers
	--INSERT  INTO [master].[dbo].[resource_governor_Users]
	--        ( [NetworkID] ,
	--          [Name]
	--        )
	--VALUES  ( 'AWACGBL\pacreedon' ,
	--          'Group-AWAC-Dep-CognosConsumers'
	--        );

    --WITH    g AS ( SELECT   ROW_NUMBER() OVER ( PARTITION BY NetworkID ORDER BY NetworkID ) AS row ,
    --                        NetworkID
    --               FROM     [master].[dbo].[resource_governor_Users]
    --             )
    --    DELETE  FROM g
    --    WHERE   row > 1;
					
					
    COMMIT TRANSACTION; 


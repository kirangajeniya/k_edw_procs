-- Database: IBNR
-- Schema: admin
-- Procedure: sp_user_add_access_monthly_ibnr


CREATE PROCEDURE admin.sp_user_add_access_monthly_ibnr
	@active_directory_user_account VARCHAR(100),
	@direct_ri_flag CHAR(1)
AS 
	/*****************************************************************************
	**		Name:	sp_user_add_access_monthly_ibnr
	**		Desc:	Add active directory user account to web UI acess for running
					monthly ibnr process for direct or ri				
					@active_directory_user_account (user account without domain)
					@direct_ri_flag only accepts d for direct or r for reinsurance 
	**
	**		Tables:  
	**			dbo.UI_User_Access
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2021-02-06	Gray Eastaugh	Initial version
						
	******************************************************************************/
BEGIN
	IF @direct_ri_flag='D'
	BEGIN
		INSERT INTO 
		IBNR.dbo.UI_User_Access
		(
			FK_UI_VALIDATION,
			UserID
		)
		SELECT 
			PK_ID, @active_directory_user_account 
		FROM 
			ibnr.dbo.UI_Validation UI
		WHERE 
			Stor_Proc_Group='Monthly' AND NOT EXISTS 
			(SELECT UA.FK_UI_VALIDATION,UA.UserID FROM IBNR.dbo.UI_User_Access UA 
				WHERE userid=@active_directory_user_account AND UA.FK_UI_VALIDATION=UI.PK_ID)
	END

	IF @direct_ri_flag='R'
	BEGIN
		INSERT INTO 
		IBNR.dbo.UI_User_Access
		(
			FK_UI_VALIDATION,
			UserID
		)
		SELECT 
			PK_ID, @active_directory_user_account 
		FROM 
			ibnr.dbo.UI_Validation UI
		WHERE 
			Stor_Proc_Group='RI MONTHLY IBNR' AND NOT EXISTS 
			(SELECT UA.FK_UI_VALIDATION,UA.UserID FROM IBNR.dbo.UI_User_Access UA 
				WHERE userid=@active_directory_user_account AND UA.FK_UI_VALIDATION=UI.PK_ID)
	END

END;
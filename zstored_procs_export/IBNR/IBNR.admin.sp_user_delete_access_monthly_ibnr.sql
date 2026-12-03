-- Database: IBNR
-- Schema: admin
-- Procedure: sp_user_delete_access_monthly_ibnr


CREATE 
PROCEDURE admin.sp_user_delete_access_monthly_ibnr
	@active_directory_user_account VARCHAR(100),
	@direct_ri_flag CHAR(1)
AS 
	/*****************************************************************************
	**		Name:	sp_user_delete_access_monthly_ibnr
	**		Desc:	Delete active directory user account to web UI acess for running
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
		DELETE UA 
		FROM 
			IBNR.dbo.UI_User_Access UA 
			JOIN ibnr.dbo.UI_Validation UI
				ON UA.FK_UI_VALIDATION=UI.PK_ID
				AND UI.Stor_Proc_Group='Monthly' 
		WHERE
			UA.UserID=@active_directory_user_account
	END

	IF @direct_ri_flag='R'
	BEGIN
		DELETE UA 
		FROM 
			IBNR.dbo.UI_User_Access UA 
			JOIN ibnr.dbo.UI_Validation UI
				ON UA.FK_UI_VALIDATION=UI.PK_ID
				AND UI.Stor_Proc_Group='RI MONTHLY IBNR' 
		WHERE
			UA.UserID=@active_directory_user_account
	END 
END 

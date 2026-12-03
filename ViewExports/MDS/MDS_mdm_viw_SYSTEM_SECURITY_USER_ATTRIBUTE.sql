
			CREATE VIEW [mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE]
			AS
			SELECT 
				[User_ID]
				,[IsAdmin]
				,[ID]
				,[Privilege_ID]
				,[AccessPermission]
			FROM  
			[mdm].[tblviwSystemSecurityUserAttribute]

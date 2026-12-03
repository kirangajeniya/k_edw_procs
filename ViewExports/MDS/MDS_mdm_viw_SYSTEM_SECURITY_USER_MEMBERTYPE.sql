
			CREATE VIEW [mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE]
			AS
			SELECT
				[User_ID]
				,[IsAdmin]
				,[IsSyncTarget]
				,[Entity_ID]
				,[ID]
				,[Privilege_ID]
				,[AccessPermission]
			FROM [mdm].[tblviwSystemSecurityUserMemberType]


			CREATE VIEW [mdm].[viw_SYSTEM_SECURITY_ROLE]
			AS
			SELECT
				[Role_ID]
				,[Model_ID]
				,[Model_PrivilegeID]
				,[Model_AccessPermission]
				,[Model_IsExplicit]
				,[Entity_ID]
				,[Entity_PrivilegeID]
				,[Entity_AccessPermission]
				,[Entity_IsExplicit]
				,[MemberType_ID]
				,[MemberType_PrivilegeID]
				,[MemberType_AccessPermission]
				,[MemberType_IsExplicit]
				,[Attribute_ID]
				,[Attribute_PrivilegeID]
				,[Attribute_AccessPermission]
				,[Attribute_IsExplicit]
			FROM
			   [mdm].[tblviwSystemSecurityRole]

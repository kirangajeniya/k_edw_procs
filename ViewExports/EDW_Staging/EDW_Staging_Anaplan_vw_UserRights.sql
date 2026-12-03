
CREATE VIEW Anaplan.vw_UserRights AS
SELECT [Anaplan_Model]
      ,[Email]
	  ,concat('Model Name: ', Anaplan_Model ,' *** Rights Given: ', Anaplan_Right_Name, ' *** Applies To: ', Applies_To)  AS [Description]
      ,[Name]
      ,[Workspace_Administrator]
      ,[Single_Sign_On]
      ,[Model_Role]
      ,[Anaplan_Right_Name]
      ,[Applies_To]
  FROM [Anaplan].[UserRights]
  WHERE Email NOT LIKE '%@anaplan%'
  AND MODEL_ROLE <> 'No Access'



CREATE VIEW kalido.att_BRKRGRP
AS

    SELECT  DISTINCT [Broker Group_Code] COLLATE DATABASE_DEFAULT AS be_cd ,
					 [Broker Group_Name] COLLATE DATABASE_DEFAULT AS be_name
    FROM  [MDS].[mdm].[Broker]
	WHERE [Broker Group_Code] IS NOT NULL
	AND [Broker Group_Name] IS NOT NULL
  


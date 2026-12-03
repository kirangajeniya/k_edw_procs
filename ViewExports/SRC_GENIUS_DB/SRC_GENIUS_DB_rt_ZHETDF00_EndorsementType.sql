
CREATE VIEW rt.ZHETDF00_EndorsementType
AS

/*****************************************************************************
**		Name:	rt.ZHETDF00_EndorsementType.sql
**		Desc:	This script creates the rt.ZHETDF00_EndorsementType view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		31/05/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 2337. INC0288704, CCB #6973.
******************************************************************************/
  SELECT 
       [ETTRLC]
      ,[ETETCD]
      ,[ETUSQ5]
      ,[ETRCID]
      ,[ETETDS]
      ,[ETETSD]
      ,[ETETC1]
      ,[ETTRRF]
      ,[ETETC2]
      ,[ETETF1]
      ,[ETETF2]
      ,[ETETF3]
      ,[ETETF4]
      ,[ETSMTY]
      ,[ETCOCD] FROM AW_SRC.genius.ZHETDF00_EndorsementType (NOLOCK) WHERE deleted_from_source IS NULL


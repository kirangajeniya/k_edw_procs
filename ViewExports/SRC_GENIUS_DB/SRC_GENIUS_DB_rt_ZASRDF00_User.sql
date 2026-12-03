
CREATE VIEW rt.ZASRDF00_User
AS

/*****************************************************************************
**		Name:	rt.ZASRDF00_User.sql
**		Desc:	This script creates the rt.ZASRDF00_User view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		31/05/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 2337. INC0288704, CCB #6973.
******************************************************************************/
  SELECT 
       [SRUSER]
      ,[SRNAME]
      ,[SRSECS] FROM AW_SRC.genius.ZASRDF00_User (NOLOCK) WHERE deleted_from_source IS NULL


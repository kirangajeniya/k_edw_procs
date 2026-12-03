
--SELECT TOP 10 * FROM premium_hongkong.uwm304_acc


CREATE VIEW premium_hongkong.uwm304_acc
AS

/*****************************************************************************
**		Name:	premium_hongkong.uwm304_acc.sql
**		Desc:	This script creates the premium_hongkong.uwm304_acc view.
**          This view contains uwm304 data from 2013 onwards and is used by
**          the accumulation procs.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**    07/05/2016  Robert Mc Gonigle  Initial version.
**                                   AccuRev 2512. INC0296568, CCB #7146.
******************************************************************************/
SELECT u304.policy
      ,u304.rencnt
      ,u304.endcnt
      ,u304.riskgp
      ,u304.riskno
      ,u304.locn1
      ,u304.locn2
      ,u304.locn3
      ,u304.ownten
      ,u304.storey
      ,u304.wall
      ,u304.floor
      ,u304.beam
      ,u304.roof
      ,u304.nohong
      ,u304.area
      ,u304.front
      ,u304.rear
      ,u304.[left]
      ,u304.[right]
      ,u304.occupy
      ,u304.occupn
      ,u304.constr
      ,u304.distct
      ,u304.clatch
      ,u304.occlim
      ,u304.fptr01
      ,u304.bptr01
      ,u304.fptr02
      ,u304.bptr02
      ,u304.pcrisk
      ,u304.locn4
      ,u304.lowflo
      ,u304.FloorNo
      ,u304.rmscom
      ,u304.rmsdat
      ,u304.rmsdis
      ,u304.lmtear
      ,u304.lmtsea
      ,u304.lmtlan
      ,u304.lmtsub
      ,u304.lmthal
      ,u304.lmtfld
      ,u304.lmtrain
      ,u304.lmtwin
      ,u304.lmttyp
      ,u304.lmttsu
      ,u304.lmttor
      ,u304.lmtwil
      ,u304.lmtvol
      ,u304.lmtice
      ,u304.lmtriot
      ,u304.intint
      ,u304.extuc
      ,u304.extus
      ,u304.extsc
      ,u304.extss
      ,u304.tda
      ,u304.pda
      ,u304.pdp
      ,u304.tdfa
      ,u304.pdfa
      ,u304.pdfp
      ,u304.pdwa
      ,u304.pdwp
      ,u304.pdta
      ,u304.pdtp
      ,u304.pdlsa
      ,u304.pdlsp
      ,u304.bidt
      ,u304.bidf
  FROM [AW_SRC].[premium_hongkong].[uwm100_delta] u100 (NOLOCK)
  JOIN [AW_SRC].[premium_hongkong].[uwm304] u304 (NOLOCK)
  ON u100.policy = u304.policy
  AND u100.rencnt = u304.rencnt
  AND u100.endcnt = u304.endcnt
  WHERE u100.archived = 0
  AND u100.trndat >= '2013-01-01'
  AND ISNULL(u304.deleted_flag, 0) != 1


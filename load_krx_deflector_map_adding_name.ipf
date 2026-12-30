#pragma TextEncoding = "UTF-8"
#pragma rtGlobals=3		// Use modern global access method and strict wave access.


// basic loader for MBS deflector maps in krx format. Feel free to distribute and/or adapt.
// written in Igor 8.04
//
// Felix Baumberger, University of Geneva Aug 21, 2019
//
// Revision Nov 4, 2020:
//		- Autodetect and read 32 bit and 64 bit versions of krx files.
//		- Autodetect recent changes in krx headers.
//
// set v_3Dflag = 1 for 3D output. 0 for 2D output

// Adaptation Nov 2023
// Load several files adding name and number
//     - detect path where files are located
//     - load spin-ARPES EDC data  
// Ji Dai and Kevin Garcia Diez, ALBA Sycnhrotron 

Function load_krx_deflector_map_adding_name(path,v_3Dflag,image_name,image_num)
   string path,image_name
	Variable v_3Dflag, image_num //image_num is a variable adding to the 2D/3D wave name
	
	Variable refnum
	Variable Is64bit
	Variable v0, v1
	Variable n_images, image_pos, header_pos, image_sizeX, image_sizeY
	Variable ii
	Variable x0, x1, y0, y1, e0, e1
	String w_basename = image_name
	String w_name,cube_name
	
	String header = PadString("", 1200, 32)	// 1200 bytes should do it
	String header_short
	
	Open/R/F="*:.krx;" refnum as path
	tic_a()
	
	// 32 bit - 64 bit autodetect: 
	// Data is written with little-endian -> The second 32 bit word is 0 for a 64 bit file unless the file contains > 2 10^9 images, which we will exclude.
	FSetPos refNum, 4
	FBinRead/B=3/F=3 refNum, v0
	if (v0 == 0)
		Is64bit = 1
	else
		Is64bit = 0
	endif
	
	// size and position of first image:
	// pointers can be 64 bit or 32 bit integers
	// data is 32 bit / 4 byte integers
	if (Is64bit)
		FSetPos refNum, 0
		FBinRead/B=3/F=6 refNum, v1					// F=6 reads 8 byte integer
		n_images = v1/3	
		
		FSetPos refNum, 8									// second number in 64-bit file starts at byte 8
		FBinRead/B=3/F=6 refNum, image_pos			// file-position of first image
		FSetPos refNum, 16
		FBinRead/B=3/F=6 refNum, image_sizeY		// Parallel detection angle
		FSetPos refNum, 24
		FBinRead/B=3/F=6 refNum, image_sizeX		// Energy coordinate
	else
		FSetPos refNum, 0
		FBinRead/B=3/F=3 refNum, v1					//F=3 reads four bytes
		n_images = v1/3	
		
		FSetPos refNum, 4									// second number in file starts at byte 4
		FBinRead/B=3/F=3 refNum, image_pos			// file-position of first image
		FSetPos refNum, 8
		FBinRead/B=3/F=3 refNum, image_sizeY		// seems to be parallel detection angle
		FSetPos refNum, 12
		FBinRead/B=3/F=3 refNum, image_sizeX		// seems to be energy coordinate
	endif
	
	// autodetect header format and get wave scaling from first header :
	header_pos = (image_pos + image_sizeX * image_sizeY + 1) * 4			// position of first header	
	FSetPos refNum, header_pos		
	FBinRead/B=3 refNum, header
	v0 = strsearch(header, "DATA:", 0)
	header_short = header[0,v0-1]
	
	if (stringmatch(header_short,"Lines*"))			
		// new headers starting with "Lines\t..."
		e0 = NumberByKey("Start K.E.", header_short,"\t","\r\n")
		e1 = NumberByKey("End K.E.", header_short,"\t","\r\n")
		x0 = NumberByKey("ScaleMin", header_short,"\t","\r\n")		// parallel detection
		x1 = NumberByKey("ScaleMax", header_short,"\t","\r\n")
		y0 = NumberByKey("MapStartX", header_short,"\t","\r\n")		// deflector
		y1 = NumberByKey("MapEndX", header_short,"\t","\r\n")
	else																
		// old header
		e0 = NumberByKey("Start K.E.", header_short,"\t","\r\n")
		e1 = NumberByKey("End K.E.", header_short,"\t","\r\n")
		x0 = NumberByKey("XScaleMin", header_short,"\t","\r\n")		// parallel detection
		x1 = NumberByKey("XScaleMax", header_short,"\t","\r\n")
		y0 = NumberByKey("YScaleMin", header_short,"\t","\r\n")		// deflector
		y1 = NumberByKey("YScaleMax", header_short,"\t","\r\n")
	endif
	
	// make a single precision floating point cube
	// 3D option is disabled for data containing a single image
	if (v_3Dflag && n_images>1)
		Make/O/N=(image_sizeY, n_images, image_sizeX) Intensity_cube		// x=parallel detection angle, y=deflector angle, z=energy
		SetScale/I x x0, x1, "deg" Intensity_cube
		SetScale/I y y0, y1, "deg" Intensity_cube
		SetScale/I z e0, e1, "eV" Intensity_cube	
		Note/K Intensity_cube, header_short		// write last header in wavenote
	endif
	
	Make/O/I/N=(image_sizeX, image_sizeY) databuffer	// note 32 bit integer format (runs faster). Change /I to /S for single precision floating point
	
	// read data & fill the cube or write individual 2D images
	for(ii = 0;ii<n_images;ii +=1)
		
		if (Is64bit)
			FSetPos refNum, (ii*3 + 1) * 8			// pointers to image positions are at bytes 8, 32, 56,... 
			FBinRead/B=3/F=6 refNum, image_pos		// this is the image position in 32 bit integers. Position in bytes is 4 times that
		else
			FSetPos refNum, (ii*3 + 1) * 4			// pointers to image positions are at bytes 4, 16, 28,... 
			FBinRead/B=3/F=3 refNum, image_pos		// this is the image position in 32 bit integers. Position in bytes is 4 times that
		endif
		
		//	read image
		FSetPos refNum, image_pos*4					// should still be OK for 64 bit
		FBinRead/B=3/F=3 refNum, databuffer
		
		// read header into string.
		FSetPos refNum, (image_pos + image_sizeX * image_sizeY + 1) * 4	// position of the header
		FBinRead/B=3 refNum, header
		v0 = strsearch(header, "DATA:", 0)
		header_short = header[0,v0-1]
	
		// paste images in 3D wave or generate one 2D wave per image (the latter is much faster)
		if (v_3Dflag && n_images>1)				
			Intensity_cube[][ii][] = databuffer[r][p]		// Note 'inverted indices' (faster than separate MatrixTranspose). x-coordinate of databuffer is energy, y is angle. Takes ~50 ms per image (at full resolution)
		else										
			w_name = w_basename + num2str(image_num)
			Duplicate/O databuffer $w_name
			//Redimension/S $w_name								// Converts to SP floating point. Is rather slow.
			SetScale/I x e0, e1, "eV" $w_name
			SetScale/I y x0, x1, "deg" $w_name
			Note/K $w_name, header_short
		endif

	endfor
	
	if (v_3Dflag && n_images>1)
	   cube_name = image_name + "_" + num2str(image_num)
	   Duplicate/O Intensity_cube $cube_name
   endif	
	

	Close refnum
	KillWaves/Z databuffer
	
	toc_a()
End

// timing functions
Function tic_a()
	Variable/G tictoc = startMSTimer
End
 
Function toc_a()
	NVAR/Z tictoc
	Variable ttTime = stopMSTimer(tictoc)
	printf "%g seconds\r", (ttTime/1e6)
	killvariables/Z tictoc
End

Function/S pend_zero(num) //to length 5
         variable num
         
         variable a
         a = strlen(num2str(num))
         
         if (a == 1)
            return ("0000"+num2str(num))
         endif
         
         if (a == 2)
            return ("000"+num2str(num))
         endif
         
         if (a == 3)
            return ("00"+num2str(num))
         endif
         
         if (a == 4)
            return ("0"+num2str(num))
         endif
         
         if (a == 5)
            return num2str(num)
         endif
End

Function/S Get_partial_path() //normal ARPES
         
         variable ref_file
         string full_path, partial_path
         
         Open/R/F="*:.krx;" ref_file
         full_path = S_fileName
         variable length
         length =strlen(full_path)
         partial_path = full_path[0,length-12]
         return partial_path
End

Function/S Get_partial_path_spin() //spin-ARPES
         
         variable ref_file
         string full_path, partial_path
         
         Open/R/F="*:.krx;" ref_file
         full_path = S_fileName
         variable length
         length =strlen(full_path)
         partial_path = full_path[0,length-7]
         return partial_path
End


Function load_multiple_krx(start_num,end_num,flag,image_name) //normal ARPES
         variable start_num,end_num,flag
         string image_name
         
         string partial_path, full_path
         partial_path = Get_partial_path()
         
         variable j
         for (j=start_num;j<end_num+1;j+=1)
             full_path = partial_path + pend_zero(j) + "_0.krx"
             load_krx_deflector_map_adding_name(full_path,flag,image_name,j)
         endfor
End

Function load_multiple_krx_spin(start_num,end_num,flag,image_name) //Spin-ARPES
         variable start_num,end_num,flag  //flag is always 1 for spin-ARPES
         string image_name
         
         string partial_path, full_path
         partial_path = Get_partial_path_spin()
         
         variable j
         for (j=start_num;j<end_num+1;j+=1)
             full_path = partial_path + num2str(j) + "S.krx"
             load_krx_deflector_map_adding_name(full_path,flag,image_name,j)
         endfor
End


         

The procedures were written using Igor Pro 8.

INSTRUCTIONS:
    This procedures are used to manage EDC spin-ARPES measurements of LOREA beamline at ALBA

    In an s-ARPES EDC multiple files are generated, each one contains the data of the different spin components
    measured at one kinetik energy of the electrons.

 1 - FIRST
         Load all the files using the function:
 		load_multiple_krx_spin(start_num,end_num,flag,image_name)
         contained in "load_krx_deflector_map_adding_name.ipf"
             IMPORTANT: [image_name] MUST end in "_"
          EXAMPLE:
              input:      load_multiple_krx_spin(1,10,0, "example_name_")
		output:   end up with 10 files: "example_name_1" ,  "example_name_2" , ... ,  "example_name_10"

 2- SECOND
        Now we have to merge all the files into one 3D wave of Igor Pro
          it will generate a 3D wave with the data of all spin components at all the different energies measured in the EDC
          the cube generated is similar to the one generated for the "*.krx" data
            spinARPES_EDC_merge(n_spin,n_files,name_wave)
        
  3 - THIRD
         Now we have to split the data for each energy component (+X, -X, +Y ...)
		split_component(cube, component, spin_index)
